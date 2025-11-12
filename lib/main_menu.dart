import 'dart:convert';
import 'package:employee_system/b_main_menu.dart';
import 'package:employee_system/global_data.dart';
import 'package:employee_system/login.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:employee_system/attendance.dart';
import 'package:employee_system/salary_view.dart';
import 'package:employee_system/profile_page.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key});

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  Map<String, dynamic>? totalLeaves;
  Map<String, dynamic>? balanceLeaves;
  bool isLoadingLeaves = false;
  String? errorLeaves;

  @override
  void initState() {
    super.initState();
    fetchLeaveSummary();
  }

  Future<void> fetchLeaveSummary() async {
    setState(() {
      isLoadingLeaves = true;
      errorLeaves = null;
    });

    try {
      final totalUrl = Uri.parse(
        "http://portal.ci.lk:8070/api/leaves/TotalLeaveCountSetJanFirst",
      );
      final balanceUrl = Uri.parse(
        "http://portal.ci.lk:8070/api/leaves/BlanceLeaveCount",
      );

      final totalResponse = await http.get(
        totalUrl,
        headers: {'Authorization': 'Bearer $authToken'},
      );
      final balanceResponse = await http.get(
        balanceUrl,
        headers: {'Authorization': 'Bearer $authToken'},
      );

      if (totalResponse.statusCode == 200 &&
          balanceResponse.statusCode == 200) {
        setState(() {
          totalLeaves = jsonDecode(totalResponse.body);
          balanceLeaves = jsonDecode(balanceResponse.body);
          isLoadingLeaves = false;
        });
      } else {
        setState(() {
          errorLeaves = "Failed to load leave data";
          isLoadingLeaves = false;
        });
      }
    } catch (e) {
      setState(() {
        errorLeaves = "Error fetching leaves: $e";
        isLoadingLeaves = false;
      });
    }
  }

  final List<String> _pageTitles = [
    'Dashboard',
    'Attendance',
    'Salary View',
    'Profile',
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  List<Widget> get _pages => [
    _buildHomePage(),
    const AttendancePage(),
    const SalaryView(),
    const ProfilePage(),
  ];

  Future<bool> _onWillPop() async {
    if (_selectedIndex != 0) {
      // If not on Home, go to Home first
      setState(() => _selectedIndex = 0);
      _pageController.jumpToPage(0);
      return false;
    } else {
      // If already on Home, go back to previous screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainMenu1()),
      );
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          // add a manual leading back button to navigate to MainMenu1
          leading: Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 10.0),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black, size: 28),
              onPressed: () async {
                if (_selectedIndex != 0) {
                  // Go to Home first
                  setState(() => _selectedIndex = 0);
                  _pageController.jumpToPage(0);
                } else {
                  // Already on Home → Go back to MainMenu1
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const MainMenu1()),
                  );
                }
              },
              tooltip: 'Back',
            ),
          ),

          automaticallyImplyLeading: false,
          elevation: 0,
          toolbarHeight: 80,
          title: Padding(
            padding: const EdgeInsets.only(top: 15.0),
            child: Text(
              _pageTitles[_selectedIndex],
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          centerTitle: true,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12.0, top: 10),
              child: IconButton(
                icon: const Icon(
                  Icons.power_settings_new,
                  color: Colors.red,
                  size: 30,
                ),
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                  );
                },
                tooltip: "Logout",
              ),
            ),
          ],
        ),
        body: PageView(
          controller: _pageController,
          onPageChanged: (index) => setState(() => _selectedIndex = index),
          children: _pages,
        ),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: const Color(0xFF3B5BF4),
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
            BottomNavigationBarItem(
              icon: Icon(Icons.access_time),
              label: "Attendance",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long),
              label: "Salary",
            ),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
          ],
        ),
      ),
    );
  }

  Widget _buildHomePage() {
    final displayName = username ?? "User";

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Welcome Back! $displayName",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Manage your staff details efficiently.",
                  style: TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Dashboard buttons
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 1.1,
            children: [
              _buildDashboardCard(
                icon: Icons.check_circle_outline,
                title: "Check Attendance",
                subtitle: "View your attendance records.",
                color: const Color(0xFF3B5BF4),
                onTap: () => _onItemTapped(1),
              ),
              _buildDashboardCard(
                icon: Icons.receipt_long,
                title: "Salary View",
                subtitle: "Access salary details.",
                color: const Color(0xFF3B5BF4),
                onTap: () => _onItemTapped(2),
              ),
            ],
          ),

          const SizedBox(height: 25),

          // 🟢 Leave Summary Section
          if (isLoadingLeaves)
            const Center(child: CircularProgressIndicator())
          else if (errorLeaves != null)
            Center(
              child: Text(
                errorLeaves!,
                style: const TextStyle(color: Colors.red),
              ),
            )
          else if (totalLeaves != null && balanceLeaves != null)
            _buildLeaveSummaryCard(),
        ],
      ),
    );
  }

  Widget _buildDashboardCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color,
              child: Icon(icon, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveSummaryCard() {
    final total = totalLeaves!;
    final balance = balanceLeaves!;

    // Helper for safe conversion
    int toInt(dynamic v) {
      if (v == null) return 0;
      if (v is int) return v;
      if (v is double) return v.toInt();
      if (v is String) {
        final i = int.tryParse(v);
        if (i != null) return i;
        final d = double.tryParse(v);
        if (d != null) return d.toInt();
      }
      if (v is num) return v.toInt();
      return 0;
    }

    Map<String, Map<String, int>> leaveData = {
      "Annual": {
        "Total": toInt(total["reanual"]),
        "Remain": toInt(balance["Annual"]),
      },
      "Casual": {
        "Total": toInt(total["recasual"]),
        "Remain": toInt(balance["Casual"]),
      },
      "Medical": {
        "Total": toInt(total["remedical"]),
        "Remain": toInt(balance["Medical"]),
      },
      "Study": {
        "Total": toInt(total["restusyleave"]),
        "Remain": toInt(balance["Study"]),
      },
    };

    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Leave Summary",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Icon(Icons.event_note_rounded, color: Colors.blue.shade700),
              ],
            ),
            const SizedBox(height: 12),

            // Leave items
            Column(
              children: leaveData.entries.map((entry) {
                final leaveType = entry.key;
                final total = entry.value["Total"] ?? 0;
                final remain = entry.value["Remain"] ?? 0;
                final taken = total - remain;
                final progress = total == 0
                    ? 0.0
                    : (taken / total).clamp(0.0, 1.0);

                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            leaveType,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "${(progress * 100).toStringAsFixed(1)}% used",
                            style: TextStyle(
                              color: progress > 0.8
                                  ? Colors.redAccent
                                  : Colors.blueGrey,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Progress bar
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(10),
                        color: Colors.blueAccent,
                        backgroundColor: Colors.blue.shade100,
                      ),
                      const SizedBox(height: 8),

                      // Info chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _buildInfoChip("Total", total, Colors.indigoAccent),
                          _buildInfoChip("Taken", taken, Colors.orangeAccent),
                          _buildInfoChip("Remain", remain, Colors.green),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(String label, int value, Color color) {
    return Chip(
      backgroundColor: color.withOpacity(0.15),
      labelPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(backgroundColor: color, radius: 4),
          const SizedBox(width: 5),
          Text(
            "$label: $value",
            style: TextStyle(
              color: _getReadableColor(color),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Color _getReadableColor(Color color) {
    // Slightly darken bright accent colors for text contrast
    final hsl = HSLColor.fromColor(color);
    final darkened = hsl.withLightness((hsl.lightness - 0.25).clamp(0.0, 1.0));
    return darkened.toColor();
  }
}
