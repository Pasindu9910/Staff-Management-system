import 'package:flutter/material.dart';

class LeaveMaintenancePage extends StatelessWidget {
  const LeaveMaintenancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave Maintenance'),
        automaticallyImplyLeading: false,
      ),
      body: const Center(
        child: Text(
          'Welcome to Leave Maintenance Page',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
