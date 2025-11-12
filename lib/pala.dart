// import 'package:flutter/material.dart';
// import 'package:mobile_scanner/mobile_scanner.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';

// import 'global_data.dart' as GlobalData;

// class QRReaderPage extends StatefulWidget {
//   const QRReaderPage({super.key});

//   @override
//   State<QRReaderPage> createState() => _QRReaderPageState();
// }

// class _QRReaderPageState extends State<QRReaderPage> {
//   bool _isScanned = false;
//   bool _isSending = false;
//   bool _showSuccess = false;
//   bool _showOutOfRange = false; // ❌ Out of allowed radius message

//   @override
//   void initState() {
//     super.initState();
//     _requestLocationPermission();
//   }

//   Future<void> _requestLocationPermission() async {
//     LocationPermission permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//     }
//   }

//   Future<void> _handleQRCode(String qrData) async {
//     if (_isScanned) return;
//     setState(() => _isScanned = true);

//     setState(() => _isSending = true);

//     // Decode QR JSON
//     Map<String, dynamic> qrMap;
//     try {
//       qrMap = jsonDecode(qrData);
//     } catch (e) {
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(const SnackBar(content: Text("Invalid QR Code ❌")));
//       setState(() => _isSending = false);
//       return;
//     }

//     // Extract data from QR
//     String branch = qrMap["branch"] ?? "Unknown";
//     double qrLat = qrMap["latitude"]?.toDouble() ?? 0.0;
//     double qrLng = qrMap["longitude"]?.toDouble() ?? 0.0;

//     // Get EPF from global data
//     String? epf = GlobalData.epf;

//     // Get current location
//     Position userPos = await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );

//     double userLat = userPos.latitude;
//     double userLng = userPos.longitude;

//     // ✅ Calculate distance in meters
//     double distance = Geolocator.distanceBetween(
//       qrLat,
//       qrLng,
//       userLat,
//       userLng,
//     );

//     // ✅ Check distance condition (50 meters)
//     if (distance > 50) {
//       // Out of allowed location radius ❌
//       setState(() {
//         _isSending = false;
//         _showOutOfRange = true;
//       });

//       await Future.delayed(const Duration(seconds: 2));
//       if (mounted) Navigator.pop(context);
//       return;
//     }

//     // ✅ If within required distance → send to API
//     try {
//       await http.post(
//         Uri.parse("http://portal.ci.lk:9050/emp/v1/savelog"),
//         headers: {"Content-Type": "application/json"},
//         body: jsonEncode({
//           "epf": "80$epf",
//           "branch": branch,
//           "latitude": userLat,
//           "longitude": userLng,
//         }),
//       );
//     } catch (_) {}

//     setState(() {
//       _isSending = false;
//       _showSuccess = true;
//     });

//     await Future.delayed(const Duration(seconds: 2));
//     if (mounted) Navigator.pop(context);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       appBar: AppBar(
//         title: const Text("QR Scanner"),
//         backgroundColor: Colors.black,
//       ),
//       body: Stack(
//         children: [
//           MobileScanner(
//             onDetect: (capture) {
//               final code = capture.barcodes.first.rawValue;
//               if (code != null) _handleQRCode(code);
//             },
//           ),

//           // ⏳ Loading Overlay
//           if (_isSending)
//             Container(
//               color: Colors.black54,
//               child: const Center(
//                 child: CircularProgressIndicator(color: Colors.white),
//               ),
//             ),

//           // ✅ Success Card
//           if (_showSuccess)
//             Center(
//               child: Card(
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(15),
//                 ),
//                 elevation: 12,
//                 child: const Padding(
//                   padding: EdgeInsets.symmetric(vertical: 25, horizontal: 30),
//                   child: Text(
//                     "✅ Your attendance has been submitted",
//                     textAlign: TextAlign.center,
//                     style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
//                   ),
//                 ),
//               ),
//             ),

//           // ❌ Out of Range Card
//           if (_showOutOfRange)
//             Center(
//               child: Card(
//                 color: Colors.red.shade600,
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(15),
//                 ),
//                 elevation: 12,
//                 child: const Padding(
//                   padding: EdgeInsets.symmetric(vertical: 25, horizontal: 30),
//                   child: Text(
//                     "⚠️ You are not in the required premises.\nAttendance cannot be registered.",
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 17,
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
// }
