import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:employee_system/global_data.dart'; // 👈 import the global variable

Future<void> fetchAttendance() async {
  final url = Uri.parse("http://122.20.21.127:8040/attendance/view");

  final response = await http.get(
    url,
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $authToken', // 👈 using your global token here
    },
  );

  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    print("Attendance Data: $data");
  } else {
    print("Failed to fetch attendance: ${response.body}");
  }
}
