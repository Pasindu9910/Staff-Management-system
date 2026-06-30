import 'package:employee_system/login.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with TickerProviderStateMixin {
  static final Uri _updateUri = Uri.parse(
    'http://172.20.11.162:8001/App/StaffApp/Update',
  );
  late AnimationController _controller1;
  late AnimationController _controller2;

  late Animation<Offset> _offset1;
  late Animation<Offset> _offset2;

  bool _isCheckingVersion = false;
  bool _versionValid = true;
  final String _currentVersion = "2"; // Hardcoded version for id=2

  @override
  void initState() {
    super.initState();

    // Animations
    _controller1 = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _controller2 = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _offset1 = Tween<Offset>(
      begin: const Offset(-2, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller1, curve: Curves.easeOut));

    _offset2 = Tween<Offset>(
      begin: const Offset(2, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller2, curve: Curves.easeOut));

    _controller1.forward().whenComplete(() {
      _controller2.forward();
    });

    // Version check temporarily disabled.
    // _checkVersion();
  }

  Future<void> _checkVersion() async {
    try {
      final response = await http.get(
        Uri.parse('https://portal.ci.lk:9010/api/v8/getLastversion'),
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        final serverVersion = data.firstWhere(
          (element) => element['id'] == 2,
          orElse: () => null,
        )?['version'];

        if (serverVersion != null && serverVersion == _currentVersion) {
          setState(() {
            _versionValid = true;
          });
        } else {
          _showUpdateDialog();
        }
      } else {
        _showUpdateDialog(); // API failure treated as version mismatch
      }
    } catch (e) {
      _showUpdateDialog(); // Exception treated as version mismatch
    } finally {
      setState(() {
        _isCheckingVersion = false;
      });
    }
  }

  void _showUpdateDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Update Required'),
        content: const Text('Please update to the newer version'),
        actions: [
          ElevatedButton(
            onPressed: () async {
              final launched = await launchUrl(
                _updateUri,
                mode: LaunchMode.externalApplication,
              );

              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to open the update link'),
                  ),
                );
              }
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller1.dispose();
    _controller2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3B5BF4),
      body: SafeArea(
        child: Center(
          child: _isCheckingVersion
              ? const CircularProgressIndicator(color: Colors.white)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/Logo.png', height: 200),
                    const SizedBox(height: 40),

                    SlideTransition(
                      position: _offset1,
                      child: const Text(
                        "For the people",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'cursive',
                        ),
                      ),
                    ),

                    SlideTransition(
                      position: _offset2,
                      child: const Text(
                        "By the people",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'cursive',
                        ),
                      ),
                    ),

                    const SizedBox(height: 60),

                    ElevatedButton(
                      onPressed: _versionValid
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginPage(),
                                ),
                              );
                            }
                          : null, // Disable button if version invalid
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _versionValid
                            ? Colors.white
                            : Colors.grey,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        "PROCEED TO LOGIN",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
