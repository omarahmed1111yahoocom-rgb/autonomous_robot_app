import 'package:autonomous_waiter/datasources/restaurant_datasources.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../../datasources/auth_datasource.dart';

class Step2RestaurantInfo extends StatefulWidget {
  final String adminUserId;
  final void Function(
    String restaurantId,
    String floorId,
  ) onNext;
  final VoidCallback onBack;

  const Step2RestaurantInfo({
    super.key,
    required this.adminUserId,
    required this.onNext,
    required this.onBack,
  });

  @override
  State<Step2RestaurantInfo> createState() => _Step2RestaurantInfoState();
}

class _Step2RestaurantInfoState extends State<Step2RestaurantInfo> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _robotSerialController = TextEditingController();

  final _restaurantDatasource = RestaurantDatasource();
  final _authDatasource = AuthDatasource();
  final _imagePicker = ImagePicker();

  Uint8List? _logoBytes;
  String? _logoExtension;

  TimeOfDay _openingTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _closingTime = const TimeOfDay(hour: 23, minute: 0);

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _robotSerialController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final pickedFile = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (pickedFile == null) return;

    final bytes = await pickedFile.readAsBytes();
    final extension = pickedFile.path.split('.').last;

    setState(() {
      _logoBytes = bytes;
      _logoExtension = extension;
    });
  }

  Future<void> _pickTime({required bool isOpening}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isOpening ? _openingTime : _closingTime,
    );
    if (picked == null) return;
    setState(() {
      if (isOpening) {
        _openingTime = picked;
      } else {
        _closingTime = picked;
      }
    });
  }

  String _formatTimeForDb(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  String _formatTimeForDisplay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _next() async {
    if (!_formKey.currentState!.validate()) return;

    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser == null) {
      setState(() {
        _errorMessage =
            'You are not authenticated. Please confirm your email or log in before creating the restaurant.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Validate robot serial number (required)
      final serialInput = _robotSerialController.text.trim();

      final robot = await _restaurantDatasource.findRobotBySerial(serialInput);

      if (robot == null) {
        setState(() {
          _errorMessage = 'No robot found with serial number "$serialInput".';
          _isLoading = false;
        });
        return;
      }

      final robotId = robot['id'] as String;
      final alreadyAssigned =
          await _restaurantDatasource.isRobotAlreadyAssigned(robotId);

      if (alreadyAssigned) {
        setState(() {
          _errorMessage =
              'Robot "$serialInput" is already assigned to another restaurant.';
          _isLoading = false;
        });
        return;
      }

      // 2. Upload logo if one was picked
      String? logoUrl;
      if (_logoBytes != null && _logoExtension != null) {
        logoUrl = await _restaurantDatasource.uploadLogo(
          fileBytes: _logoBytes!,
          fileExtension: _logoExtension!,
        );
      }

      // 3. Create the restaurant
      final restaurant = await _restaurantDatasource.createRestaurant(
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        phone: _phoneController.text.trim(),
        email: _emailController.text.trim(),
        logoUrl: logoUrl,
      );

      // 4. Link the admin user to the restaurant
      await _authDatasource.linkAdminToRestaurant(
        userId: widget.adminUserId,
        restaurantId: restaurant.id,
      );

      // 5. Create the single default floor for this restaurant
      final floorId =
          await _restaurantDatasource.createDefaultFloor(restaurant.id);

      // 6. Assign the validated robot to the restaurant + floor
      await _restaurantDatasource.assignRobotToRestaurant(
        restaurantId: restaurant.id,
        robotId: robotId,
        floorId: floorId,
      );

      // 7. Save business hours (same time for all 7 days)
      final openTimeStr = _formatTimeForDb(_openingTime);
      final closeTimeStr = _formatTimeForDb(_closingTime);

      await _restaurantDatasource.setBusinessHours(
        restaurantId: restaurant.id,
        openTime: openTimeStr,
        closeTime: closeTimeStr,
      );

      // 8. Move to next step
      widget.onNext(restaurant.id, floorId);
    } on PostgrestException catch (e) {
      setState(
        () => _errorMessage =
            'Database error: ${e.message}. This may be due to Row Level Security blocking inserts. Ensure the user is authenticated or adjust table policies.',
      );
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Restaurant Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF9B1C1C),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tell us about your restaurant.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 28),

            // Logo picker
            Center(
              child: GestureDetector(
                onTap: _isLoading ? null : _pickLogo,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBDCCB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF9B1C1C).withOpacity(0.3),
                      width: 2,
                    ),
                    image: _logoBytes != null
                        ? DecorationImage(
                            image: MemoryImage(_logoBytes!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _logoBytes == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_rounded,
                              color: Color(0xFF9B1C1C),
                              size: 32,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Logo',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF9B1C1C),
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 24),

            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Restaurant Name',
                prefixIcon: Icon(Icons.storefront_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Name is required' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Address',
                prefixIcon: Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Address is required' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Phone is required' : null,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Restaurant Email',
                prefixIcon: Icon(Icons.email_outlined),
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
              controller: _robotSerialController,
              decoration: const InputDecoration(
                labelText: 'Robot Serial Number',
                hintText: 'e.g. RBT-0001',
                prefixIcon: Icon(Icons.smart_toy_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Robot serial number is required'
                  : null,
            ),
            const SizedBox(height: 24),

            const Text(
              'Business Hours',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF9B1C1C),
              ),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isLoading ? null : () => _pickTime(isOpening: true),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Color(0xFF9B1C1C)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Opens',
                          style:
                              TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                        Text(
                          _formatTimeForDisplay(_openingTime),
                          style: const TextStyle(
                            color: Color(0xFF9B1C1C),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isLoading ? null : () => _pickTime(isOpening: false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Color(0xFF9B1C1C)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Closes',
                          style:
                              TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                        Text(
                          _formatTimeForDisplay(_closingTime),
                          style: const TextStyle(
                            color: Color(0xFF9B1C1C),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.redAccent),
                textAlign: TextAlign.center,
              ),
            ],

            const SizedBox(height: 32),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : widget.onBack,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: Color(0xFF9B1C1C)),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(color: Color(0xFF9B1C1C)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _isLoading ? null : _next,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF9B1C1C),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Next'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}