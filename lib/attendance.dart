import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'global_data.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  final TextEditingController _startDateController = TextEditingController();
  final TextEditingController _endDateController = TextEditingController();
  final TextEditingController _leaveDateController = TextEditingController();

  bool isLoading = false;
  bool isLeaveLoading = false;
  String? error;
  String? leaveError;
  String? leaveResult;
  List<dynamic> attendanceData = [];

  /// DATE PICKER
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

  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  Map<String, List<dynamic>> _groupByDate(List<dynamic> data) {
    final Map<String, List<dynamic>> grouped = {};

    for (var item in data) {
      final date = item['c_date'] ?? 'Unknown';
      if (!grouped.containsKey(date)) {
        grouped[date] = [];
      }
      grouped[date]!.add(item);
    }

    return grouped;
  }

  /// FETCH ATTENDANCE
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
      final response = await http.get(
        url,
        headers: {'Authorization': 'Bearer $authToken'},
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

  /// FETCH LEAVE COUNT
  Future<void> fetchLeaveCount() async {
    String date = _leaveDateController.text.trim();

    if (date.isEmpty) {
      setState(() {
        leaveError = "Please select a date.";
      });
      return;
    }

    setState(() {
      isLeaveLoading = true;
      leaveError = null;
      leaveResult = null;
    });

    final url = Uri.parse(
      'http://portal.ci.lk:8070/api/attendance/shortleave?enddate=$date',
    );

    try {
      final response = await http.get(
        url,
        headers: {'Authorization': 'Bearer $authToken'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          leaveResult = jsonEncode(data);
          isLeaveLoading = false;
        });
      } else {
        setState(() {
          leaveError = "Failed to fetch leave count (${response.statusCode})";
          isLeaveLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        leaveError = "Error: $e";
        isLeaveLoading = false;
      });
    }
  }

  Widget _buildInfoRow(IconData icon, Color color, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(fontSize: 16, color: Colors.grey[800]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[50],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// ------------------ ATTENDANCE CARD ------------------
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
                                "Check Attendance",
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

            if (error != null)
              Text(
                error!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),

            if (attendanceData.isNotEmpty)
              ..._groupByDate(attendanceData).entries.map((entry) {
                final date = entry.key;
                final records = entry.value;

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 5,
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.blueAccent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              "🟢 ${date.split(' ')[0]}",
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueAccent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...records.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final record = entry.value;
                          String label = idx == 0
                              ? 'In time'
                              : (idx == 1 ? 'Out time' : 'Time');

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.access_time,
                                  color: Colors.blueAccent,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "$label: ${record['c_time'] ?? 'N/A'}",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        "Location: ${record['c_location'] ?? 'N/A'}",
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              }),

            const SizedBox(height: 30),

            /// ------------------ LEAVE COUNT CARD ------------------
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
                      "Check Leave Count",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _leaveDateController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: "Select Date (yyyy-mm-dd)",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.date_range),
                      ),
                      onTap: () => _selectDate(context, _leaveDateController),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLeaveLoading ? null : fetchLeaveCount,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isLeaveLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Check Leave Count",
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

            if (leaveError != null)
              Text(
                leaveError!,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),

            if (leaveResult != null)
              Builder(
                builder: (_) {
                  dynamic data;
                  try {
                    data = jsonDecode(leaveResult!);
                  } catch (_) {
                    return Card(
                      color: Colors.red[50],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          "Invalid response format",
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    );
                  }

                  if (data is Map && data.isNotEmpty) {
                    final month = data['month'] ?? 'N/A';
                    final totalHours =
                        data['total_apply_shortleave_hours']?.toString() ??
                        'N/A';
                    final remainingHours =
                        data['remaining_hours']?.toString() ?? 'N/A';

                    return Card(
                      elevation: 5,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "📋 Leave Summary",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Divider(thickness: 1.2, color: Colors.green),
                            const SizedBox(height: 10),

                            _buildInfoRow(
                              Icons.calendar_today,
                              Colors.blueAccent,
                              "Month",
                              month,
                            ),
                            const SizedBox(height: 10),
                            _buildInfoRow(
                              Icons.access_time,
                              Colors.orangeAccent,
                              "Total Short Leave Hours",
                              totalHours,
                            ),
                            const SizedBox(height: 10),
                            _buildInfoRow(
                              Icons.timelapse,
                              Colors.purpleAccent,
                              "Remaining Hours",
                              remainingHours,
                            ),
                          ],
                        ),
                      ),
                    );
                  } else {
                    return Card(
                      color: Colors.yellow[50],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          "No leave records found for the selected date.",
                          style: TextStyle(fontSize: 16, color: Colors.orange),
                        ),
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
