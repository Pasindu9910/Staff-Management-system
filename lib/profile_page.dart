import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'global_data.dart';
// Notifications plugin removed due to build problems; use in-app dialog instead.

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Map<String, dynamic>? employeeData;
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    // Fetch profile data
    fetchProfileData();
  }

  Future<void> fetchProfileData() async {
    const url = 'http://portal.ci.lk:8070/employee/personaldetails';
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $authToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        setState(() {
          employeeData = data;
          isLoading = false;
        });

        firstName = data['firstName']?.toString();
        location = data['location']?.toString();

        // After data is set, check for birthday and show an in-app dialog
        _checkAndShowBirthday();
      } else {
        setState(() {
          error = 'Failed to load data (${response.statusCode})';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error: $e';
        isLoading = false;
      });
    }
  }

  void _checkAndShowBirthday() {
    try {
      final dobRaw = employeeData?['dateOfBirth'];
      if (dobRaw == null) return;

      DateTime? dob;
      // Try common formats: ISO 8601 or dd/MM/yyyy or yyyy-MM-dd
      if (dobRaw is String) {
        // Try ISO parse first
        try {
          dob = DateTime.parse(dobRaw);
        } catch (_) {
          // Try common day/month/year with slashes
          final parts = dobRaw.split(RegExp(r'[\/-]'));
          if (parts.length == 3) {
            // Guess order: if first part length == 4 then yyyy-mm-dd
            if (parts[0].length == 4) {
              final y = int.tryParse(parts[0]);
              final m = int.tryParse(parts[1]);
              final d = int.tryParse(parts[2]);
              if (y != null && m != null && d != null) dob = DateTime(y, m, d);
            } else {
              final d = int.tryParse(parts[0]);
              final m = int.tryParse(parts[1]);
              final y = int.tryParse(parts[2]);
              if (y != null && m != null && d != null) dob = DateTime(y, m, d);
            }
          }
        }
      } else if (dobRaw is int) {
        // Maybe epoch millis
        dob = DateTime.fromMillisecondsSinceEpoch(dobRaw);
      }

      if (dob == null) return;

      final now = DateTime.now();
      if (dob.month == now.month && dob.day == now.day) {
        final name =
            '${employeeData?['firstName'] ?? ''} ${employeeData?['surname'] ?? ''}'
                .trim();
        const message =
            'May your birthday be as wonderful as you are! (੭ˊᵕˋ)੭🎂';
        // Show in-app dialog
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Happy Birthday! 🎉'),
              content: Text('$message\n\n$name'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      // ignore parsing errors
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[50],

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            )
          : employeeData == null
          ? const Center(child: Text('No data available'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: 5,
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            Icons.account_circle,
                            size: 80,
                            color: Colors.blueAccent,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            employeeData!['firstName'] ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            employeeData!['designation'] ?? 'Employee',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  _buildSectionTitle('Personal Information'),
                  _buildInfoCard(
                    'Full Name',
                    employeeData!['surname'] ?? 'N/A',
                    Icons.person,
                  ),
                  _buildInfoCard('Gender', employeeData!['gender'], Icons.male),
                  _buildInfoCard(
                    'Date of Birth',
                    employeeData!['dateOfBirth'],
                    Icons.cake,
                  ),
                  _buildInfoCard('NIC', employeeData!['nic'], Icons.badge),
                  _buildInfoCard(
                    'Marital Status',
                    employeeData!['marragists'],
                    Icons.favorite_border,
                  ),
                  _buildInfoCard(
                    'Religion',
                    employeeData!['religious'],
                    Icons.account_balance,
                  ),

                  const SizedBox(height: 20),
                  _buildSectionTitle('Work Information'),
                  _buildInfoCard(
                    'Employee ID',
                    employeeData!['empid'],
                    Icons.card_membership,
                  ),
                  _buildInfoCard(
                    'Department',
                    employeeData!['department'],
                    Icons.apartment,
                  ),
                  _buildInfoCard(
                    'Designation',
                    employeeData!['designation'],
                    Icons.work,
                  ),
                  _buildInfoCard(
                    'Employment Mode',
                    employeeData!['empmode'],
                    Icons.flag_circle,
                  ),
                  _buildInfoCard(
                    'Company',
                    employeeData!['company'],
                    Icons.business_center,
                  ),
                  _buildInfoCard(
                    'Location',
                    employeeData!['location'],
                    Icons.location_on,
                  ),
                  _buildInfoCard(
                    'Date of Appointment',
                    employeeData!['doa'],
                    Icons.calendar_today,
                  ),
                  _buildInfoCard(
                    'Retirement Date',
                    employeeData!['doret'],
                    Icons.event_note,
                  ),

                  const SizedBox(height: 20),
                  _buildSectionTitle('Contact Information'),
                  _buildInfoCard(
                    'Telephone',
                    employeeData!['telephoneNumber'],
                    Icons.phone,
                  ),
                  _buildInfoCard(
                    'Address Line 1',
                    employeeData!['addressLine1'],
                    Icons.home,
                  ),
                  _buildInfoCard(
                    'Address Line 2',
                    employeeData!['addressLine2'],
                    Icons.home_outlined,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 16),
      child: Row(
        children: [
          Container(width: 5, height: 25, color: Colors.blueAccent),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blueAccent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String label, dynamic value, IconData icon) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        leading: Icon(icon, color: Colors.blueAccent),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(value?.toString() ?? 'N/A'),
      ),
    );
  }
}
