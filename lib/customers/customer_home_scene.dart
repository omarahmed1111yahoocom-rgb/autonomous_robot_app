import 'package:autonomous_waiter/customers/qr_scan_scene.dart';
import 'package:flutter/material.dart';
import 'view_restaurant/ViewRestaurantsScreen.dart';

const Color kPrimaryColor = Color(0xFF9B1C1C);
const Color kAccentColor = Color(0xFF9B1C1C);
const Color kBackgroundColor = Color(0xFFF5EDE3);
const Color kCardColor = Color(0xFFF3E6D8);

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE3),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.restaurant_rounded,
                  size: 72,
                  color: Color(0xFF9B1C1C),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Welcome!',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF9B1C1C),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'What would you like to do?',
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 48),

                // ── I am at the Restaurant ──
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const QrScanScreen()),
                      );
                    },
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text("I'm at the Restaurant"),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF5B3A29),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Browse Restaurants ──
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ViewRestaurantsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Browse Restaurants'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF9B1C1C),
                      side: const BorderSide(color: Color(0xFF9B1C1C)),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      textStyle: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
