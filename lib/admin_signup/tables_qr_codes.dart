import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class TableQrCodesScreen extends StatefulWidget {
  final List<Map<String, dynamic>> tables;

  const TableQrCodesScreen({super.key, required this.tables});

  @override
  State<TableQrCodesScreen> createState() => _TableQrCodesScreenState();
}

class _TableQrCodesScreenState extends State<TableQrCodesScreen> {
  bool _isGeneratingPdf = false;

  @override
  void initState() {
    super.initState();
    // Force portrait for this screen
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  void dispose() {
    // ✅ Restore all orientations — do NOT re-lock landscape here
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  Future<Uint8List> _generatePdfBytes() async {
    final pdf = pw.Document();

    // Generate QR images as bytes for each table
    final List<Map<String, dynamic>> qrData = [];
    for (final table in widget.tables) {
      final qrImage = await QrPainter(
        data: table['id'] as String,
        version: QrVersions.auto,
        gapless: true,
      ).toImageData(300);
      qrData.add({
        'table_number': table['table_number'],
        'bytes': qrImage!.buffer.asUint8List(),
      });
    }

    // Build PDF pages, 4 QR codes per page
    const int perPage = 4;
    for (int i = 0; i < qrData.length; i += perPage) {
      final pageItems = qrData.sublist(
        i,
        (i + perPage > qrData.length) ? qrData.length : i + perPage,
      );

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) {
            return pw.GridView(
              crossAxisCount: 2,
              childAspectRatio: 0.85,
              children: pageItems.map((item) {
                return pw.Container(
                  margin: const pw.EdgeInsets.all(12),
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 1),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Expanded(
                        child: pw.Image(
                          pw.MemoryImage(item['bytes'] as Uint8List),
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'Table ${item['table_number']}',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  Future<void> _printPdf() async {
    setState(() => _isGeneratingPdf = true);
    try {
      final bytes = await _generatePdfBytes();
      await Printing.layoutPdf(
        onLayout: (format) async => bytes,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error printing: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  Future<void> _savePdfToDevice() async {
    setState(() => _isGeneratingPdf = true);
    try {
      final bytes = await _generatePdfBytes();
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'table_qr_codes_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(bytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved to: ${file.path}'),
            backgroundColor: const Color(0xFF9B1C1C),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving PDF: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGeneratingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5EDE3),
      appBar: AppBar(
        title: const Text('Table QR Codes'),
        backgroundColor: const Color(0xFF9B1C1C),
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            onPressed: _isGeneratingPdf ? null : _printPdf,
            icon: const Icon(Icons.print_rounded),
            tooltip: 'Print',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Print or save these QR codes and place them on the matching tables.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 13),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                  childAspectRatio: 0.8,
                ),
                itemCount: widget.tables.length,
                itemBuilder: (context, index) {
                  final table = widget.tables[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD9C4B0)),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: QrImageView(
                            data: table['id'] as String,
                            version: QrVersions.auto,
                            backgroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Table ${table['table_number']}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF9B1C1C),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isGeneratingPdf ? null : _savePdfToDevice,
                      icon: _isGeneratingPdf
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_alt_rounded),
                      label: const Text('Save PDF to Device'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF9B1C1C),
                        side: const BorderSide(color: Color(0xFF9B1C1C)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF9B1C1C),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Continue to Menu Setup'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}