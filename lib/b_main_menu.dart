import 'package:employee_system/login.dart';
import 'package:employee_system/main_menu.dart';
import 'package:employee_system/qrreader.dart';
import 'package:employee_system/student_portal.dart';
import 'package:flutter/material.dart';

class MainMenu1 extends StatelessWidget {
  const MainMenu1({super.key});

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Override system back button
        Navigator.of(
          context,
        ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginPage()));
        return false; // prevent default pop
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFDF9FF),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: false,

          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Main Menu",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // vertically aligned cards
              _buildMenuCard(
                icon: Icons.people_alt_rounded,
                title: "Personal Information",
                description: "View and manage staff details.",
                color: Colors.blue,
                onTap: () {
                  _navigateWithSlide(context, const MainMenu());
                },
              ),
              const SizedBox(height: 16),
              _buildMenuCard(
                icon: Icons.menu_book_rounded,
                title: "Video Portal",
                description: "Access study materials and guides.",
                color: Colors.deepPurple,
                onTap: () {
                  _navigateWithSlide(context, const StudyPortalPage());
                },
              ),
              const SizedBox(height: 16),
              _buildMenuCard(
                icon: Icons.qr_code_2_rounded,
                title: "Attendance Marker",
                description: "Scan QR code easily to notify your attendance.",
                color: Colors.green,
                onTap: () {
                  _navigateWithSlide(context, const QRReaderPage());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: color.withOpacity(0.15),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// smooth slide animation navigation
  void _navigateWithSlide(BuildContext context, Widget page) {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0); // slide from right
          const end = Offset.zero;
          final tween = Tween(
            begin: begin,
            end: end,
          ).chain(CurveTween(curve: Curves.ease));
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
      ),
    );
  }
}
