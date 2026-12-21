import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class RobotCallScreen extends StatelessWidget {
  final String restaurantName;
  final String tableNumber;

  const RobotCallScreen({
    super.key,
    required this.restaurantName,
    required this.tableNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE3),
      appBar: AppBar(
        title: const Text('Calling the Robot'),
        backgroundColor: const Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                restaurantName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF9B1C1C),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Table $tableNumber',
                style: const TextStyle(fontSize: 16, color: Colors.black54),
              ),
              const SizedBox(height: 40),
              Expanded(
                child: Center(
                  child: Lottie.asset(
                    'assets/lottie/robot_splash.json',
                    repeat: false,
                    width: 300,
                    height: 300,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'The robot is on its way to your table!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF9B1C1C),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF9B1C1C),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Back to Ordering'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
