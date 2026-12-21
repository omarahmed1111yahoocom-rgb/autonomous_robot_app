import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'order_mode_screen.dart';

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final _client = Supabase.instance.client;
  bool _isProcessing = false;
  String? _errorMessage;

  Future<void> _handleScannedCode(String tableId) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      // 1. Look up the table by its id
      final tableRow = await _client
          .from('tables')
          .select()
          .eq('id', tableId)
          .single();

      final restaurantId = tableRow['restaurant_id'] as String;

      // 2. Look up the restaurant using that restaurant_id
      final restaurantRow = await _client
          .from('restaurants')
          .select()
          .eq('id', restaurantId)
          .single();

      // 3. Create a session for this table
      final sessionRow = await _client
          .from('sessions')
          .insert({
            'table_id': tableId,
            'is_active': true,
          })
          .select()
          .single();

      final sessionId = sessionRow['id'] as String;

      // 4. Mark the table as occupied
      await _client
          .from('tables')
          .update({'status': 'occupied'})
          .eq('id', tableId);

      if (!mounted) return;

      // 5. Go to the order mode choice screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderModeScreen
          (
            restaurantId: restaurantId,
            restaurantName: restaurantRow['name'] as String,
            logoUrl: restaurantRow['logo_url'] as String?,
            tableId: tableId,
            tableNumber: tableRow['table_number'] as String,
            sessionId: sessionId,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Invalid QR code. Please scan a valid table code.';
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan Table QR Code'),
        backgroundColor: const Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              final barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final code = barcodes.first.rawValue;
                if (code != null) {
                  _handleScannedCode(code);
                }
              }
            },
          ),

          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),

          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),

          if (_errorMessage != null)
            Positioned(
              bottom: 32,
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade700,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}