import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:geolocator/geolocator.dart'; // 📌 Import geolocator

class QRReaderPage extends StatefulWidget {
  const QRReaderPage({super.key});

  @override
  State<QRReaderPage> createState() => _QRReaderPageState();
}

class _QRReaderPageState extends State<QRReaderPage> {
  // State to track if mock location is detected
  bool isMockLocationDetected = false;

  @override
  void initState() {
    super.initState();
    // Start checking for mock location when the widget is created
    _checkForMockLocation();
  }

  // 🔎 Function to check for GPS Spoofing / Mock Location
  Future<void> _checkForMockLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check location service
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled. Handle appropriately.
      return;
    }

    // Check location permissions
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // Permissions denied. Handle appropriately.
        return;
      }
    }

    // Attempt to get the current position
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.bestForNavigation,
      );

      // 🛑 The crucial check for Mock Locations (Android only)
      if (position.isMocked) {
        if (mounted) {
          setState(() {
            isMockLocationDetected = true;
          });
          _showProhibitedSoftwareMessage();
        }
      } else {
        if (mounted) {
          setState(() {
            isMockLocationDetected = false;
          });
        }
      }
    } catch (e) {
      // Handle errors during location retrieval
      print("Error getting location: $e");
    }
  }

  // 🚫 Function to display the required message
  void _showProhibitedSoftwareMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "⚠️ You are using prohibited software (Mock Location enabled). Please close it to proceed.",
        ),
        duration: Duration(seconds: 10), // Give the user time to read
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("QR Reader")),
      body: Stack(
        children: [
          // 1. The Mobile Scanner
          MobileScanner(
            onDetect: (BarcodeCapture capture) {
              // Only process the QR code if no mock location is detected
              if (isMockLocationDetected) {
                _showProhibitedSoftwareMessage(); // Re-show the message
                return;
              }

              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final code = barcodes.first.rawValue ?? "";
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text("QR Code: $code")));
              }
            },
          ),

          // 2. Optional: Overlay to block scanning if spoofing is active
          if (isMockLocationDetected)
            Container(
              color: Colors.black54, // Dim the scanner view
              alignment: Alignment.center,
              child: const Text(
                "Scanning Blocked\nProhibited Software Detected",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
