import 'dart:convert';
import 'package:employee_system/global_data.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class WfhAttendance extends StatefulWidget {
  const WfhAttendance({super.key});

  @override
  State<WfhAttendance> createState() => _WfhAttendanceState();
}

class _WfhAttendanceState extends State<WfhAttendance>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  final String apiUrl =
      "http://portal.ci.lk:8070/attendance/Attendancesaleswfh";

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// ---------- API CALL ----------
  Future<void> sendAttendance({required String type, String? task}) async {
    try {
      if (authToken == null || authToken!.isEmpty) {
        _showMessage(
          "Error",
          "Authentication token not found. Please login again.",
        );
        return;
      }

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $authToken",
        },
        body: jsonEncode({"type": type, "task": task ?? ""}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        _showMessage("Success", "Attendance marked successfully ✅");
      } else {
        debugPrint("STATUS: ${response.statusCode}");
        debugPrint("BODY: ${response.body}");
        _showMessage(
          "Error",
          "Failed to submit attendance (${response.statusCode})",
        );
      }
    } catch (e) {
      debugPrint("EXCEPTION: $e");
      _showMessage("Error", "Something went wrong. Please try again.");
    }
  }

  /// ---------- DIALOGS ----------
  void _showMessage(String title, String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  Future<void> _handleOut() async {
    TextEditingController taskController = TextEditingController();

    // Task input dialog
    final task = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Task Performed"),
        content: TextField(
          controller: taskController,
          decoration: const InputDecoration(hintText: "Enter task done today"),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (taskController.text.trim().isNotEmpty) {
                Navigator.pop(context, taskController.text.trim());
              }
            },
            child: const Text("Next"),
          ),
        ],
      ),
    );

    if (task == null) return;

    // Confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirmation"),
        content: const Text(
          "Are you sure you want to submit your OUT attendance?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("No"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Yes"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      sendAttendance(type: "out", task: task);
    }
  }

  /// ---------- UI ----------
  Widget attendanceButton({
    required String text,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 300,
          width: 370,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.6),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('WFH Attendance'), centerTitle: true),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            attendanceButton(
              text: "IN",
              color: Colors.green,
              onTap: () {
                sendAttendance(type: "in", task: null);
              },
            ),
            const SizedBox(height: 40),
            attendanceButton(
              text: "OUT",
              color: Colors.red.shade300,
              onTap: _handleOut,
            ),
          ],
        ),
      ),
    );
  }
}
