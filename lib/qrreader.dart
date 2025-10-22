import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart'; // Add this dependency in pubspec.yaml

class QRReaderPage extends StatelessWidget {
  const QRReaderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("QR Reader")),
      body: MobileScanner(
        onDetect: (BarcodeCapture capture) {
          final List<Barcode> barcodes = capture.barcodes;
          if (barcodes.isNotEmpty) {
            final code = barcodes.first.rawValue ?? "";
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text("QR Code: $code")));
          }
        },
      ),
    );
  }
}
