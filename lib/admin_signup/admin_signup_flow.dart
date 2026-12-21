import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'steps/step1_create_account.dart';
import 'steps/step2_restaurant_info.dart';
import 'steps/step3_restaurant_layout.dart';

import 'steps/step4_create_menu.dart';

class AdminSignupFlow extends StatefulWidget {
  const AdminSignupFlow({super.key});

  @override
  State<AdminSignupFlow> createState() => _AdminSignupFlowState();
}

class _AdminSignupFlowState extends State<AdminSignupFlow> {
  int _currentStep = 0;

  String? _adminUserId;
  String? _restaurantId;

  final List<dynamic> _layoutItems = [];
  final List<dynamic> _menuItems = [];

  static const List<String> _stepLabels = [
    'Account',
    'Restaurant',
    'Layout',
    'Menu',
  ];


  static const List<IconData> _stepIcons = [
    Icons.person_rounded,
    Icons.storefront_rounded,
    Icons.grid_view_rounded,
    Icons.restaurant_menu_rounded,
  ];

  @override
  void initState() {
    super.initState();
    // Start in portrait
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  void dispose() {
    // Always restore to all orientations when the flow exits
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  void _setOrientation(int step) {
    if (step == 2) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }
  void _nextStep() {
    if (_currentStep < 3) {
      setState(() => _currentStep++);
      _setOrientation(_currentStep);
    } else {
      _finish();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _setOrientation(_currentStep);
    }
  }

  void _finish() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Restaurant Registered!'),
        content: const Text(
          'Your restaurant is now live. Customers can find and order from it.',
        ),
        actions: [
          FilledButton(
            onPressed: () {
              // REMOVE the setPreferredOrientations call that was here
              Navigator.of(context).popUntil((route) => route.isFirst);
              Navigator.pushReplacementNamed(context, '/login');
            },
            child: const Text('Go to Login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF6E3),
      appBar: AppBar(
        title: const Text('Register Restaurant'),
        backgroundColor: const Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildTimeline(),
          const Divider(height: 1),
          Expanded(child: _buildCurrentStep()),
        ],
      ),
    );
  }

  Widget _buildTimeline() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Row(
        children: List.generate(_stepLabels.length * 2 - 1, (index) {
          if (index.isOdd) {
            final stepIndex = index ~/ 2;
            final isPast = stepIndex < _currentStep;
            return Expanded(
              child: Container(
                height: 2,
                color: isPast
                    ? const Color(0xFF9B1C1C)
                    : const Color(0xFFD9C4B0),
              ),
            );
          }

          final stepIndex = index ~/ 2;
          final isPast = stepIndex < _currentStep;
          final isCurrent = stepIndex == _currentStep;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isPast
                      ? const Color(0xFF9B1C1C)
                      : isCurrent
                      ? const Color(0xFF9B1C1C)
                      : const Color(0xFFD9C4B0),
                  border: isCurrent
                      ? Border.all(color: const Color(0xFF9B1C1C), width: 2)
                      : null,
                ),
                child: Icon(
                  isPast ? Icons.check_rounded : _stepIcons[stepIndex],
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _stepLabels[stepIndex],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isCurrent ? const Color(0xFF9B1C1C) : Colors.black45,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return Step1CreateAccount(
          onNext: (userId) {
            setState(() => _adminUserId = userId);
            _nextStep();
          },
        );
      case 1:
        return Step2RestaurantInfo(
          adminUserId: _adminUserId!,
          onNext: (String restaurantId, String _) {
            setState(() => _restaurantId = restaurantId);
            _nextStep();
          },
          onBack: _previousStep,
        );
      case 2:
        return Step3RestaurantLayout(
          restaurantId: _restaurantId!,
          items: _layoutItems,
          onNext: _nextStep,
          onBack: _previousStep,
        );
      case 3:
        return Step4CreateMenu(
          restaurantId: _restaurantId!,
          menuItems: _menuItems,
          onFinish: _finish,
          onBack: _previousStep,
        );
      default:
        return const SizedBox();
    }
  }
}