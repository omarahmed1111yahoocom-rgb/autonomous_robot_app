import 'package:autonomous_waiter/customers/restaurant_session.dart';
import 'package:autonomous_waiter/datasources/robot_task_data_source.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../datasources/restaurant_datasources.dart';

class OrderModeScreen extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  final String? logoUrl;
  final String tableId;
  final String tableNumber;
  final String sessionId;

  const OrderModeScreen({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    this.logoUrl,
    required this.tableId,
    required this.tableNumber,
    required this.sessionId,
  });

  @override
  State<OrderModeScreen> createState() => _OrderModeScreenState();
}

class _OrderModeScreenState extends State<OrderModeScreen> {
  final _restaurantDatasource = RestaurantDatasource();
  final _robotTaskDatasource = RobotTaskDatasource();
  bool _isCallingRobot = false;

  Future<void> _callTheRobot() async {
    if (_isCallingRobot) return;

    setState(() => _isCallingRobot = true);

    try {
      // 1. Check rate limit for this session
      final hasRecent =
          await _robotTaskDatasource.hasRecentRequest(widget.sessionId);

      if (hasRecent) {
        if (!mounted) return;
        setState(() => _isCallingRobot = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You already called the robot recently. Please wait before calling again.',
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      // 2. Get the robot assigned to this restaurant
      final robotId = await _restaurantDatasource
          .getRobotIdForRestaurant(widget.restaurantId);

      if (robotId == null) {
        if (!mounted) return;
        setState(() => _isCallingRobot = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No robot is currently assigned to this restaurant.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      // 3. Create the robot task
      await _robotTaskDatasource.createTakeOrderTask(
        robotId: robotId,
        tableId: widget.tableId,
        sessionId: widget.sessionId,
      );

      setState(() => _isCallingRobot = false);

      if (!mounted) return;

      // 4. Show the confirmation popup
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Lottie.asset(
                  'assets/lottie/robot_splash.json',
                  width: 180,
                  height: 180,
                  repeat: true,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Calling the Robot...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF9B1C1C),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'The robot will arrive at your table shortly.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(
                    'Close',
                    style: TextStyle(color: Color(0xFF9B1C1C)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCallingRobot = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error calling robot: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE3),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLogoOrIcon(),
              const SizedBox(height: 20),

              Text(
                widget.restaurantName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF9B1C1C),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Table ${widget.tableNumber}',
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),

              const SizedBox(height: 40),

              const Text(
                'How would you like to order?',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5B3A29),
                ),
              ),
              const SizedBox(height: 20),

              // ── Manual Ordering ──
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RestaurantSessionScreen(
                          restaurantName: widget.restaurantName,
                          tableNumber: widget.tableNumber,
                          restaurantId: widget.restaurantId,
                          tableId: widget.tableId,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.phone_android_rounded),
                  label: const Text('Order Manually (App)'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF9B1C1C),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // ── Call the Robot ──
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isCallingRobot ? null : _callTheRobot,
                  icon: _isCallingRobot
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.smart_toy_rounded),
                  label: const Text('Call the Robot'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF9B1C1C),
                    side: const BorderSide(color: Color(0xFF9B1C1C)),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogoOrIcon() {
    if (widget.logoUrl != null && widget.logoUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          widget.logoUrl!,
          width: 90,
          height: 90,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallbackIcon(),
        ),
      );
    }
    return _fallbackIcon();
  }

  Widget _fallbackIcon() {
    return Container(
      width: 90,
      height: 90,
      decoration: BoxDecoration(
        color: const Color(0xFF9B1C1C).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Icon(
        Icons.restaurant_menu_rounded,
        size: 44,
        color: Color(0xFF9B1C1C),
      ),
    );
  }
}