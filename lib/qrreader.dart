import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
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
  bool _mockLocationDetected = false;

  @override
  void initState() {
    super.initState();
    _initializeScanner();
  }

  /// ✅ Always run this when the page opens
  Future<void> _initializeScanner() async {
    await _requestPermissions();

    // Always check for mock location — no matter what
    await _checkForMockLocation();

    if (!_mockLocationDetected) {
      setState(() => _permissionsGranted = true);
    }
  }

  /// ✅ Ask for permissions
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

    if (locationPermission == LocationPermission.denied ||
        cameraStatus.isDenied) {
      await _showPopup(
        "❌ Camera and Location permissions are required.",
        isError: true,
      );
      Navigator.pop(context);
    }
  }

  /// ✅ Always check for mock/spoofed location
  Future<void> _checkForMockLocation() async {
    try {
      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (pos.isMocked) {
        _mockLocationDetected = true;
        await _showPopup(
          "🚫 Mock location detected!\n\nPlease disable any fake GPS or location spoofing apps before using the QR scanner.",
          isError: true,
        );
        Navigator.pop(context);
      }
    } catch (e) {
      await _showPopup("❌ Unable to verify location.\n$e", isError: true);
      Navigator.pop(context);
    }
  }

  /// ✅ Popup function (auto closes after 6 seconds)
  Future<void> _showPopup(
    String message, {
    bool isError = false,
    String? epf,
    String? branch,
    String? employeeBranch,
    double? latitude,
    double? longitude,
  }) async {
    if (!mounted) return;

    double? resolvedLatitude = latitude;
    double? resolvedLongitude = longitude;

    if (isError && (resolvedLatitude == null || resolvedLongitude == null)) {
      try {
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        resolvedLatitude = pos.latitude;
        resolvedLongitude = pos.longitude;
      } catch (_) {
        resolvedLatitude = null;
        resolvedLongitude = null;
      }
    }

    final now = DateTime.now();
    final currentDate = DateFormat('yyyy-MM-dd').format(now);
    final currentTime = DateFormat('HH:mm:ss').format(now);
    final displayMessage = isError
        ? [
            message,
            '',
            'Date: $currentDate',
            'Time: $currentTime',
            'Latitude: ${resolvedLatitude?.toStringAsFixed(6) ?? 'Unavailable'}',
            'Longitude: ${resolvedLongitude?.toStringAsFixed(6) ?? 'Unavailable'}',
            'EPF: ${epf ?? GlobalData.epf ?? 'Not available'}',
            'Branch: ${branch ?? 'Not available'}',
            if (employeeBranch != null) 'Employee Branch: $employeeBranch',
          ].join('\n')
        : message;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        content: Text(
          displayMessage,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );

    await Future.delayed(const Duration(seconds: 6));

    if (mounted && Navigator.canPop(context)) {
      Navigator.of(context).pop();
    }
  }

  /// ✅ QR scanning logic
  Future<void> _handleQRCode(String qrData) async {
    if (_isScanned || _mockLocationDetected) return;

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
      await _showPopup(
        "❌ EPF not found in global data.",
        isError: true,
        branch: branchFromQR,
      );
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
      }
    } catch (_) {
      branchFromAPI = null;
    }

    bool allowAttendance = false;
    if (branchFromQR == "Colombo-HQ") {
      allowAttendance = true;
    } else if (branchFromAPI == null || branchFromAPI.isEmpty) {
      allowAttendance = true;
    } else if (branchFromAPI.trim() == branchFromQR.trim()) {
      allowAttendance = true;
    }

    if (!allowAttendance) {
      final employeeBranch =
          branchFromAPI == null || branchFromAPI.trim().isEmpty
          ? "Not found"
          : branchFromAPI.trim();

      await _showPopup(
        "🚫 You are not authorized to scan this branch's QR code.",
        isError: true,
        epf: epf,
        branch: branchFromQR,
        employeeBranch: employeeBranch,
      );
      setState(() => _isSending = false);
      Navigator.pop(context);
      return;
    }

    // ✅ Double-check location (also detects mock again)
    Position userPos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    if (userPos.isMocked) {
      await _showPopup(
        "🚫 Mock location detected!\nPlease disable fake GPS apps before marking attendance.",
        isError: true,
        epf: epf,
        branch: branchFromQR,
      );
      setState(() => _isSending = false);
      Navigator.pop(context);
      return;
    }

    double distance = Geolocator.distanceBetween(
      qrLat,
      qrLng,
      userPos.latitude,
      userPos.longitude,
    );

    if (distance > 50) {
      await _showPopup(
        "⚠️ You are authorized to mark attendance, but not within the required premises.\nPlease move closer to the branch.",
        isError: true,
        epf: epf,
        branch: branchFromQR,
      );
      setState(() => _isSending = false);
      Navigator.pop(context);
      return;
    }

    try {
      // Format EPF to 6 digits: leading '8' + zero-padded to 5 digits
      String rawEpf = epf.replaceAll(RegExp(r"\D"), "");
      String formattedEpf = '8' + rawEpf.padLeft(5, '0');

      await http.post(
        Uri.parse("http://portal.ci.lk:9050/emp/v1/savelog"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "epf": formattedEpf,
          "branch": branchFromQR,
          "latitude": userPos.latitude,
          "longitude": userPos.longitude,
        }),
      );
      await _showPopup("✅ Your attendance has been submitted successfully!");
    } catch (e) {
      await _showPopup(
        "❌ Failed to save attendance.\n$e",
        isError: true,
        epf: epf,
        branch: branchFromQR,
      );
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
