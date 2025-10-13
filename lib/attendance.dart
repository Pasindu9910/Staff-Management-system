import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'global_data.dart'; // contains authToken and epf

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  bool isLoading = false;
  String? error;
  List<dynamic> attendanceData = [];

  // --- DatePicker method ---
  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    DateTime initialDate = DateTime.now();
    if (controller.text.isNotEmpty) {
      try {
        initialDate = DateTime.parse(controller.text);
      } catch (_) {}
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      controller.text =
          "${picked.year}-${_twoDigits(picked.month)}-${_twoDigits(picked.day)}";
    }
  }

  // Helper to add leading zero
  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  Future<void> fetchAttendance() async {
    String startDate = _startDateController.text.trim();
    String endDate = _endDateController.text.trim();

    if (startDate.isEmpty || endDate.isEmpty) {
      setState(() {
        error = "Please select both start and end dates";
      });
      return;
    }

    if (epf == null || epf!.isEmpty) {
      setState(() {
        error = "EPF not available. Please login first.";
      });
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
      attendanceData = [];
    });

    final url = Uri.parse(
      'http://portal.ci.lk:8070/attendance/AttendanceRange/$startDate/$endDate',
    );

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode([
          {"epf": epf, "c_date": "", "c_time": "", "c_location": ""},
        ]),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          attendanceData = data;
          isLoading = false;
        });
      } else {
        setState(() {
          error = "Failed to fetch attendance (${response.statusCode})";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = "Error: $e";
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[50],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // --- Input Card ---
            Card(
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      "Select Date Range",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _startDateController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: "Start Date (yyyy-mm-dd)",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.date_range),
                      ),
                      onTap: () => _selectDate(context, _startDateController),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _endDateController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: "End Date (yyyy-mm-dd)",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.date_range),
                      ),
                      onTap: () => _selectDate(context, _endDateController),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : fetchAttendance,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Fetch Attendance",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // --- Error Message ---
            if (error != null)
              Text(
                error!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),

            // --- Attendance Cards ---
            if (attendanceData.isNotEmpty)
              ...attendanceData.map(
                (item) => Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 3,
                  child: ListTile(
                    leading: const Icon(
                      Icons.access_time,
                      color: Colors.blueAccent,
                    ),
                    title: Text("Date: ${item['c_date'] ?? 'N/A'}"),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Time: ${item['c_time'] ?? 'N/A'}"),
                        Text("Location: ${item['c_location'] ?? 'N/A'}"),
                        Text("EPF: ${item['epf'] ?? 'N/A'}"),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
