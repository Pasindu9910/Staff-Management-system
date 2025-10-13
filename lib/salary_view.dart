import 'package:flutter/material.dart';

class SalaryView extends StatelessWidget {
  const SalaryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Salary View'),
        automaticallyImplyLeading: false,
      ),
      body: const Center(
        child: Text(
          'Salary details will appear here.',
          style: TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
