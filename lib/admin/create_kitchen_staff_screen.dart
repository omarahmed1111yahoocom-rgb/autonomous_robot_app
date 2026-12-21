import 'package:flutter/material.dart';

import '../datasources/staff_datasource.dart';
import 'admin_tools_screen.dart' show kPrimaryColor, kBackgroundColor;

class CreateKitchenStaffScreen extends StatefulWidget {
  const CreateKitchenStaffScreen({super.key});

  @override
  State<CreateKitchenStaffScreen> createState() =>
      _CreateKitchenStaffScreenState();
}

class _CreateKitchenStaffScreenState extends State<CreateKitchenStaffScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _stationController = TextEditingController();

  final _datasource = StaffDatasource();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _stationController.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final restaurantId = await _datasource.fetchAdminRestaurantId();

      await _datasource.createKitchenStaffAccount(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        restaurantId: restaurantId,
        station: _stationController.text.trim().isEmpty
            ? null
            : _stationController.text.trim(),
      );

      if (!mounted) return;
      setState(() {
        _successMessage =
            'Kitchen staff account created for ${_emailController.text.trim()}.';
        _nameController.clear();
        _emailController.clear();
        _passwordController.clear();
        _stationController.clear();
      });
    } catch (e) {
      setState(() => _errorMessage = 'Could not create account: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      appBar: AppBar(
        title: const Text('Create Kitchen Staff'),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: kPrimaryColor.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: kPrimaryColor, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'This creates a login for kitchen staff at your restaurant. '
                          'Share the email and password with them directly.',
                          style:
                              TextStyle(fontSize: 13, color: kPrimaryColor),
                        ),
                      ),
                    ],
                  ),
                ),

                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Email is required';
                    if (!v.contains('@')) return 'Enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Password is required';
                    if (v.length < 6) return 'At least 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _stationController,
                  decoration: const InputDecoration(
                    labelText: 'Station (optional)',
                    hintText: 'e.g. Grill, Drinks',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _isLoading ? null : _createAccount,
                  style: FilledButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Create Account'),
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(_errorMessage!,
                      style: const TextStyle(color: Colors.redAccent),
                      textAlign: TextAlign.center),
                ],

                if (_successMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(_successMessage!,
                      style: const TextStyle(color: Colors.green),
                      textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}