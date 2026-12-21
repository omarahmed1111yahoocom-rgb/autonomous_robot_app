import 'dart:async';
import 'package:flutter/material.dart';
import 'package:autonomous_waiter/customers/datasources/customer_datasource.dart';

// Matches the color scheme in menus_screen.dart and customer_home_scene.dart
const Color _kRed = Color(0xFF9B1C1C);
const Color _kBrown = Color(0xFF5B3A29);
const Color _kBg = Color(0xFFF5EDE3);

/// The ordered list of statuses a customer's order passes through.
/// 'cancelled' is handled separately since it's not part of the normal flow.
const List<String> _kStatusFlow = [
  'pending',
  'confirmed',
  'preparing',
  'ready',
  'delivered',
];

const Map<String, String> _kStatusLabel = {
  'pending': 'Order Received',
  'confirmed': 'Order Confirmed',
  'preparing': 'Being Prepared',
  'ready': 'Ready for Pickup',
  'delivered': 'Delivered!',
  'cancelled': 'Cancelled',
};

const Map<String, String> _kStatusSubtitle = {
  'pending': 'Your order has been sent to the kitchen.',
  'confirmed': 'The kitchen has confirmed your order.',
  'preparing': 'The kitchen is preparing your food.',
  'ready': 'Your food is ready! The waiter is on the way.',
  'delivered': 'Enjoy your meal!',
  'cancelled': 'This order was cancelled.',
};

const Map<String, IconData> _kStatusIcon = {
  'pending': Icons.receipt_long_rounded,
  'confirmed': Icons.check_circle_outline_rounded,
  'preparing': Icons.outdoor_grill_rounded,
  'ready': Icons.room_service_rounded,
  'delivered': Icons.celebration_rounded,
  'cancelled': Icons.cancel_outlined,
};

/// Estimated minutes per stage — shown as a rough countdown hint.
const Map<String, int> _kEstimatedMinutes = {
  'pending': 2,
  'confirmed': 1,
  'preparing': 15,
  'ready': 3,
  'delivered': 0,
};

class OrderTrackingScreen extends StatefulWidget {
  final String orderId;
  final String restaurantName;
  final String tableNumber;
  final double orderTotal;

  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    required this.restaurantName,
    required this.tableNumber,
    required this.orderTotal,
  });

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen> {
  final _datasource = CustomerDatasource();

  String _status = 'pending';
  bool _isCancelled = false;
  Timer? _pollingTimer;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStatus();
    // Poll every 5 seconds for status updates from kitchen staff.
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _fetchStatus(),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchStatus() async {
    try {
      final status = await _datasource.fetchOrderStatus(widget.orderId);
      if (mounted) {
        setState(() {
          _status = status;
          _isCancelled = status == 'cancelled';
          _isLoading = false;
        });
        // Stop polling once the order is in a terminal state.
        if (status == 'delivered' || status == 'cancelled') {
          _pollingTimer?.cancel();
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int get _currentStepIndex {
    final index = _kStatusFlow.indexOf(_status);
    return index == -1 ? 0 : index;
  }

  int get _estimatedMinutesRemaining {
    int total = 0;
    for (int i = _currentStepIndex; i < _kStatusFlow.length - 1; i++) {
      total += _kEstimatedMinutes[_kStatusFlow[i]] ?? 0;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('Order Status'),
        backgroundColor: _kRed,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).popUntil(
              (route) => route.isFirst,
            ),
            child: const Text('Home', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 20),
                  if (_isCancelled)
                    _buildCancelledCard()
                  else ...[
                    _buildEstimateCard(),
                    const SizedBox(height: 20),
                    _buildTimeline(),
                  ],
                  const SizedBox(height: 20),
                  _buildOrderInfo(),
                ],
              ),
            ),
    );
  }

  Widget _buildHeaderCard() {
    final label = _kStatusLabel[_status] ?? _status;
    final icon = _kStatusIcon[_status] ?? Icons.receipt_long_rounded;
    final subtitle = _kStatusSubtitle[_status] ?? '';
    final isDelivered = _status == 'delivered';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _isCancelled
            ? Colors.red.shade50
            : isDelivered
                ? Colors.green.shade50
                : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _kRed.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Animated pulsing icon for active states
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.9, end: 1.0),
            duration: const Duration(milliseconds: 600),
            builder: (context, scale, child) => Transform.scale(
              scale: scale,
              child: child,
            ),
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _isCancelled
                    ? Colors.red.shade100
                    : isDelivered
                        ? Colors.green.shade100
                        : _kRed.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: _isCancelled
                    ? Colors.red
                    : isDelivered
                        ? Colors.green
                        : _kRed,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _isCancelled
                  ? Colors.red
                  : isDelivered
                      ? Colors.green
                      : _kBrown,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildEstimateCard() {
    final minutes = _estimatedMinutesRemaining;
    if (_status == 'delivered') return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: _kRed,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.access_time_rounded, color: Colors.white, size: 28),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Estimated time remaining',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Text(
                minutes == 0
                    ? 'Almost there!'
                    : '~$minutes minute${minutes == 1 ? '' : 's'}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Progress',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: _kBrown,
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(_kStatusFlow.length, (index) {
            final stepStatus = _kStatusFlow[index];
            final isDone = index < _currentStepIndex;
            final isCurrent = index == _currentStepIndex;
            final isLast = index == _kStatusFlow.length - 1;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Timeline dot and connector line
                Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDone
                            ? Colors.green
                            : isCurrent
                                ? _kRed
                                : Colors.grey.shade200,
                        border: isCurrent
                            ? Border.all(color: _kRed, width: 3)
                            : null,
                      ),
                      child: Icon(
                        isDone
                            ? Icons.check_rounded
                            : _kStatusIcon[stepStatus] ?? Icons.circle,
                        size: 14,
                        color: isDone || isCurrent
                            ? Colors.white
                            : Colors.grey.shade400,
                      ),
                    ),
                    if (!isLast)
                      Container(
                        width: 2,
                        height: 36,
                        color: isDone ? Colors.green : Colors.grey.shade200,
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _kStatusLabel[stepStatus] ?? stepStatus,
                          style: TextStyle(
                            fontWeight: isCurrent
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isDone
                                ? Colors.green
                                : isCurrent
                                    ? _kBrown
                                    : Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(height: 2),
                          Text(
                            _kStatusSubtitle[stepStatus] ?? '',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCancelledCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: const Column(
        children: [
          Icon(Icons.cancel_outlined, color: Colors.red, size: 40),
          SizedBox(height: 12),
          Text(
            'This order was cancelled by the kitchen.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 6),
          Text(
            'Please speak to the staff or place a new order.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Details',
            style: TextStyle(fontWeight: FontWeight.bold, color: _kBrown),
          ),
          const SizedBox(height: 10),
          _infoRow(Icons.storefront_rounded, widget.restaurantName),
          const SizedBox(height: 6),
          _infoRow(Icons.table_restaurant_rounded,
              'Table ${widget.tableNumber}'),
          const SizedBox(height: 6),
          _infoRow(
            Icons.receipt_rounded,
            'Total: \$${widget.orderTotal.toStringAsFixed(2)}',
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _kRed),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 14)),
        ),
      ],
    );
  }
}
