import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'global_data.dart' as GlobalData;

class QRReaderPage extends StatefulWidget {
  const QRReaderPage({super.key});

  @override
  State<QRReaderPage> createState() => _QRReaderPageState();
}

class _QRReaderPageState extends State<QRReaderPage> {
  bool _isScanned = false;
  bool _isSending = false;
  bool _permissionsGranted = false;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  /// ✅ Request both location and camera permissions
  Future<void> _requestPermissions() async {
    LocationPermission locationPermission = await Geolocator.checkPermission();
    if (locationPermission == LocationPermission.denied ||
        locationPermission == LocationPermission.deniedForever) {
      locationPermission = await Geolocator.requestPermission();
    }

    var cameraStatus = await Permission.camera.status;
    if (!cameraStatus.isGranted) {
      cameraStatus = await Permission.camera.request();
    }

    if ((locationPermission == LocationPermission.always ||
            locationPermission == LocationPermission.whileInUse) &&
        cameraStatus.isGranted) {
      setState(() => _permissionsGranted = true);
    } else {
      _showPopup(
        "❌ Camera and Location permissions are required.",
        isError: true,
      );
      Navigator.pop(context);
    }
  }

  /// ✅ Popup function (auto closes after 6 seconds)
  Future<void> _showPopup(String message, {bool isError = false}) async {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );

    await Future.delayed(const Duration(seconds: 10));

    if (mounted && Navigator.canPop(context)) {
      Navigator.of(context).pop(); // close popup
    }
  }

  Future<void> _handleQRCode(String qrData) async {
    if (_isScanned) return;
    setState(() {
      _isScanned = true;
      _isSending = true;
    });

    Map<String, dynamic> qrMap;
    try {
      qrMap = jsonDecode(qrData);
    } catch (_) {
      await _showPopup("❌ Invalid QR Code", isError: true);
      setState(() => _isSending = false);
      return;
    }

    String branchFromQR = qrMap["branch"] ?? "Unknown";
    double qrLat = (qrMap["Latitude"] ?? qrMap["latitude"] ?? 0.0).toDouble();
    double qrLng = (qrMap["Longitude"] ?? qrMap["longitude"] ?? 0.0).toDouble();
    String? epf = GlobalData.epf;

    if (epf == null || epf.isEmpty) {
      await _showPopup("❌ EPF not found in global data.", isError: true);
      setState(() => _isSending = false);
      return;
    }

    // ✅ Fetch branch from API
    String? branchFromAPI;
    try {
      final branchResponse = await http.get(
        Uri.parse("http://portal.ci.lk:9050/emp/v3/getBranchByepf/$epf"),
      );

      if (branchResponse.statusCode == 200) {
        final branchData = jsonDecode(branchResponse.body);

        if (branchData is String) {
          branchFromAPI = branchData.trim();
        } else if (branchData is Map && branchData.containsKey("branch")) {
          branchFromAPI = (branchData["branch"] ?? "").toString().trim();
        } else if (branchData is List && branchData.isNotEmpty) {
          final firstItem = branchData.first;
          if (firstItem is Map && firstItem.containsKey("branch")) {
            branchFromAPI = (firstItem["branch"] ?? "").toString().trim();
          } else if (firstItem is String) {
            branchFromAPI = firstItem.trim();
          }
        }
      } else {
        branchFromAPI = null;
      }
    } catch (e) {
      branchFromAPI = null;
    }

    // ✅ Allow attendance if API returns null/empty
    bool allowAttendance = false;

    if (branchFromQR == "Colombo-HQ") {
      allowAttendance = true;
    } else if (branchFromAPI == null || branchFromAPI.isEmpty) {
      allowAttendance = true; // API returned null/empty → allow
    } else if (branchFromAPI.trim() == branchFromQR.trim()) {
      allowAttendance = true;
    }

    if (!allowAttendance) {
      await _showPopup(
        "🚫 You are not authorized to scan this branch's QR code.",
        isError: true,
      );
      setState(() => _isSending = false);
      Navigator.pop(context);
      return;
    }

    // ✅ Get current user location
    Position userPos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    double distance = Geolocator.distanceBetween(
      qrLat,
      qrLng,
      userPos.latitude,
      userPos.longitude,
    );

    // ✅ Check distance (if authorized but outside premises)
    if (distance > 50) {
      await _showPopup(
        "⚠️ You are authorized to mark attendance for this branch, "
        "but you are not within the required premises.\n\n"
        "Please move closer to the branch location and try again.",
        isError: true,
      );
      setState(() => _isSending = false);
      Navigator.pop(context);
      return;
    }

    // ✅ Save attendance log
    try {
      await http.post(
        Uri.parse("http://portal.ci.lk:9050/emp/v1/savelog"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "epf": "80$epf",
          "branch": branchFromQR,
          "latitude": userPos.latitude,
          "longitude": userPos.longitude,
        }),
      );

      await _showPopup("✅ Your attendance has been submitted successfully!");
    } catch (e) {
      await _showPopup("❌ Failed to save attendance.\n$e", isError: true);
    }

    setState(() => _isSending = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("QR Scanner", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.black,
      ),
      body: !_permissionsGranted
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : Stack(
              children: [
                MobileScanner(
                  onDetect: (capture) {
                    final code = capture.barcodes.first.rawValue;
                    if (code != null) _handleQRCode(code);
                  },
                ),
                if (_isSending)
                  Container(
                    color: Colors.black54,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            ),
    );
  }
}
