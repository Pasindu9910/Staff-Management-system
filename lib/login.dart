import 'dart:convert';
import 'dart:async';
import 'package:employee_system/b_main_menu.dart';
import 'package:employee_system/global_data.dart';
import 'package:employee_system/welcome_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:http/http.dart' as http;
import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // BETA TEST BYPASS - remove this block before production release.
  static const bool _enableBetaOtpBypass = true;
  static const String _betaUsername = "beta";
  static const String _betaPassword = "beta123";

  late VideoPlayerController _controller;
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  bool _isLoading = false;

  String? _usernameError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset("assets/logback.mp4")
      ..initialize().then((_) {
        _controller.setLooping(true);
        _controller.setVolume(0);
        _controller.play();
        setState(() {});
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  bool _validateInputs() {
    setState(() {
      _usernameError = _usernameController.text.trim().isEmpty
          ? "Please enter your username"
          : null;
      _passwordError = _passwordController.text.trim().isEmpty
          ? "Please enter your password"
          : null;
    });

    return _usernameError == null && _passwordError == null;
  }

  bool _isBetaBypassLogin() {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    return _enableBetaOtpBypass &&
        username == _betaUsername &&
        password == _betaPassword;
  }

  Future<void> _login() async {
    if (!_validateInputs()) return;

    setState(() {
      _isLoading = true;
    });

    // BETA TEST BYPASS - remove this block before production release.
    if (_isBetaBypassLogin()) {
      authToken = "beta-test-token";
      epf = "00001";
      username = _betaUsername;
      firstName = "Beta";
      location = "Beta Test";

      await _checkDeviceIDAndProceed();
      return;
    }

    final url = Uri.parse("http://portal.ci.lk:8070/auth/gen/login");

    try {
      final response = await http
          .post(
            url,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "username": _usernameController.text.trim(),
              "password": _passwordController.text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        authToken = data["token"];
        epf = data["epf"];
        username = data["username"];
        firstName = data["fname"];
        location = data["location"];

        await _requestOtp();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Login failed. Please check credentials."),
          ),
        );
      }
    } on TimeoutException {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Login failed: Request timed out.")),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _requestOtp() async {
    final otpUrl = Uri.parse("http://portal.ci.lk:8070/otp/sms");

    try {
      final otpResponse = await http.get(
        otpUrl,
        headers: {
          "Accept": "application/json",
          "Authorization": "Bearer $authToken",
        },
      );

      if (otpResponse.statusCode == 200) {
        _showOtpDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to request OTP: ${otpResponse.statusCode}"),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("OTP Request Error: $e")));
    }
  }

  void _showOtpDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.white.withOpacity(0.95),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "OTP VERIFICATION",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.lock_outline),
                    hintText: "Enter OTP",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _otpController.clear();
                      },
                      child: const Text("Cancel"),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        final otp = _otpController.text.trim();
                        Navigator.pop(context);
                        _verifyOtp(otp);
                      },
                      child: const Text("Verify OTP"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _verifyOtp(String otp) async {
    if (otp.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enter OTP.")));
      return;
    }

    final checkUrl = Uri.parse("http://portal.ci.lk:8070/otp/checkOtp/$otp");

    try {
      final verifyResponse = await http.get(
        checkUrl,
        headers: {"Authorization": "Bearer $authToken"},
      );

      if (verifyResponse.statusCode == 200) {
        final verifyData = jsonDecode(verifyResponse.body);

        if (verifyData["otpStatus"] == "true") {
          await _checkDeviceIDAndProceed();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Invalid OTP. Please try again.")),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("OTP Error: $e")));
    }
  }

  // ✅ Get Unique Device ID (Replaces MAC)
  Future<String> _getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();

    if (kIsWeb) {
      throw Exception("Web platform is not supported for device validation.");
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidId = await AndroidId().getId();
      if (androidId != null && androidId.trim().isNotEmpty) {
        return androidId.trim();
      }
      throw Exception("Unable to read Android ID.");
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosInfo = await deviceInfo.iosInfo;
      final vendorId = iosInfo.identifierForVendor;
      if (vendorId != null && vendorId.trim().isNotEmpty) {
        return vendorId.trim();
      }
      throw Exception("Unable to read iOS identifierForVendor.");
    }

    throw Exception("Unsupported platform for device validation.");
  }

  String _formatEpfForApi(String? epfValue) {
    final rawEpf = (epfValue ?? '').replaceAll(RegExp(r"\D"), "");
    return '8' + rawEpf.padLeft(5, '0');
  }

  // ✅ Device ID Check + Save Logic
  Future<void> _checkDeviceIDAndProceed() async {
    try {
      String deviceID = await _getDeviceId();
      final formattedEpf = _formatEpfForApi(epf?.toString());

      // First check if device exists
      final checkUrl = Uri.parse(
        "http://portal.ci.lk:9050/emp/v2/getBymac/${Uri.encodeComponent(formattedEpf)}",
      );

      final response = await http.get(
        checkUrl,
        headers: {"Accept": "application/json"},
      );

      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);

        // First time login → save device
        if (data.isEmpty) {
          // Use POST method with JSON body for saving
          final saveUrl = Uri.parse("http://portal.ci.lk:9050/emp/v2/savelog");

          final saveResponse = await http.post(
            saveUrl,
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
            body: jsonEncode({"epf": formattedEpf, "mac": deviceID}),
          );

          if (saveResponse.statusCode == 200) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Device registered successfully."),
                duration: Duration(seconds: 2),
              ),
            );
            return _goToMain();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  "Failed to register device (${saveResponse.statusCode}). Please try again or contact administrator.",
                ),
                duration: const Duration(seconds: 5),
              ),
            );
            return;
          }
        } else {
          // Device exists, check if it matches
          String savedID = data[0]["mac"].toString().trim().toLowerCase();
          String currentDeviceID = deviceID.trim().toLowerCase();

          if (savedID == currentDeviceID) {
            return _goToMain();
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                duration: const Duration(seconds: 5),
                content: Text(
                  "⚠ Login blocked!\nThis account is registered to a different device. Please use the registered device or contact administrator.",
                  style: TextStyle(fontSize: 16),
                ),
              ),
            );
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Failed to check device (${response.statusCode}). Please try again.",
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error checking device: $e"),
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _goToMain() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MainMenu1()),
    );
  }

  // Intercept back navigation and always navigate to WelcomePage
  Future<bool> _onWillPop() async {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const WelcomePage()),
      (route) => false,
    );
    // we handled navigation, prevent the default pop
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_controller.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller.value.size.width,
                  height: _controller.value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            Container(color: Colors.black.withOpacity(0.3)),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      "LOG IN TO YOUR ACCOUNT",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: _usernameController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.badge_outlined),
                        hintText: "Cicl Username",
                        border: const OutlineInputBorder(),
                        errorText: _usernameError,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline),
                        hintText: "Cicl Password",
                        border: const OutlineInputBorder(),
                        errorText: _passwordError,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity, // Full width button
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B5BF4),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Log In",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
