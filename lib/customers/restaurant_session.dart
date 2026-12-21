import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'menu_screen.dart';

class RestaurantSessionScreen extends StatefulWidget {
  final String restaurantName;
  final String tableNumber;
  final String restaurantId;
  final String tableId;

  const RestaurantSessionScreen({
    super.key,
    required this.restaurantName,
    required this.tableNumber,
    required this.restaurantId,
    required this.tableId,
  });

  @override
  State<RestaurantSessionScreen> createState() =>
      _RestaurantSessionScreenState();
}

class _RestaurantSessionScreenState extends State<RestaurantSessionScreen> {
  final _client = Supabase.instance.client;
  String? _logoUrl;
  bool _isLoadingLogo = true;

  @override
  void initState() {
    super.initState();
    _fetchLogo();
  }

  Future<void> _fetchLogo() async {
    try {
      final row = await _client
          .from('restaurants')
          .select('logo_url')
          .eq('id', widget.restaurantId)
          .single();

      setState(() {
        _logoUrl = row['logo_url'] as String?;
        _isLoadingLogo = false;
      });
    } catch (e) {
      setState(() => _isLoadingLogo = false);
    }
  }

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
                _buildLogoOrIcon(),
                const SizedBox(height: 24),

                Text(
                  widget.restaurantName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5B3A29),
                  ),
                ),
                const SizedBox(height: 8),

                Text(
                  'Table ${widget.tableNumber}',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 48),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MenuScreen(
                            restaurantId: widget.restaurantId,
                            restaurantName: widget.restaurantName,
                            tableId: widget.tableId,
                            tableNumber: widget.tableNumber,
                          ),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF9B1C1C),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('View Menu'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoOrIcon() {
    if (_isLoadingLogo) {
      return const SizedBox(
        width: 96,
        height: 96,
        child: CircularProgressIndicator(),
      );
    }

    if (_logoUrl != null && _logoUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          _logoUrl!,
          width: 96,
          height: 96,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallbackIcon(),
        ),
      );
    }

    return _fallbackIcon();
  }

  Widget _fallbackIcon() {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: const Color(0xFF9B1C1C).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Icon(
        Icons.restaurant_menu_rounded,
        size: 48,
        color: Color(0xFF9B1C1C),
      ),
    );
  }
}