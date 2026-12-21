import 'package:autonomous_waiter/customers/customer_home_scene.dart';
import 'package:autonomous_waiter/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'create_restaurant_layout_screen.dart';
import 'login_screen.dart';
import 'role_selection_screen.dart';
import 'signup_screen.dart';
import 'kitchen/kitchen_orders_screen.dart';
import 'admin/admin_dashboard_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://wvesmranqtaakksftwva.supabase.co',
    anonKey: 'sb_publishable_RigP0IMXN1egyNuuYaXNng_KkKMKbpT',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Autonomous Waiter',
      theme: ThemeData(useMaterial3: true),
      home: const SplashScreen(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/role-selection': (context) => const RoleSelectionScreen(),
        '/signup': (context) => const SignupScreen(),
        '/signup/customer': (context) => const SignupScreen(),
        '/signup/kitchen': (context) => const SignupScreen(),
        '/create-restaurant-layout': (context) =>
            const CreateRestaurantLayoutScreen(),
        '/kitchen-display': (context) => const KitchenOrdersScreen(),
        '/customer-home': (context) => const CustomerHomeScreen(),
        '/admin-dashboard': (context) => const AdminDashboardScreen(),
      },
    );
  }
}

