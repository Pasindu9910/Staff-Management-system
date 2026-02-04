import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:employee_system/global_data.dart';

class SalaryView extends StatefulWidget {
  const SalaryView({super.key});

  @override
  State<SalaryView> createState() => _SalaryViewState();
}

class _SalaryViewState extends State<SalaryView> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  bool _pinVisible = false;

  Map<String, dynamic>? salarySlip;
  List<dynamic> deductions = [];
  bool isLoadingSlip = false;
  bool isLoadingDeduction = false;
  String? errorSlip;
  String? errorDeduction;

  String _twoDigits(int n) => n.toString().padLeft(2, '0');

  // Future<void> _selectDate(BuildContext context) async {
  //   // 👇 Clear previous data BEFORE picking a new date
  //   setState(() {
  //     _dateController.clear();
  //     salarySlip = null;
  //     deductions = [];
  //     errorSlip = null;
  //     errorDeduction = null;
  //   });

  //   final DateTime? picked = await showDatePicker(
  //     context: context,
  //     initialDate: DateTime.now(),
  //     firstDate: DateTime(2000),
  //     lastDate: DateTime(2100),
  //   );

  //   if (picked != null) {
  //     setState(() {
  //       _dateController.text =
  //           "${picked.year}-${_twoDigits(picked.month)}-${_twoDigits(picked.day)}";
  //     });
  //   }
  // }

  Future<void> fetchSalarySlip() async {
    String pin = _pinController.text.trim();
    String selectedDate = _dateController.text.trim();

    if (pin.isEmpty || selectedDate.isEmpty) {
      setState(() {
        errorSlip = "Please enter both PIN and Date";
      });
      return;
    }

    // 👇 Replace only the day with '10'
    DateTime parsedDate = DateTime.parse(selectedDate);
    String date =
        "${parsedDate.year}-${parsedDate.month.toString().padLeft(2, '0')}-10";

    setState(() {
      isLoadingSlip = true;
      errorSlip = null;
      salarySlip = null;
    });

    final url = Uri.parse(
      'http://portal.ci.lk:8070/sal/slip?pinenter=$pin&dateenter=$date',
    );

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        final body = response.body.trim();

        if (body.startsWith('{') || body.startsWith('[')) {
          final data = jsonDecode(body);
          setState(() {
            salarySlip = data;
            isLoadingSlip = false;
          });
        } else {
          setState(() {
            errorSlip = "Invalid response format from server.";
            isLoadingSlip = false;
          });
        }
      } else {
        setState(() {
          errorSlip = "Failed to fetch salary slip (${response.statusCode})";
          isLoadingSlip = false;
        });
      }
    } catch (e) {
      setState(() {
        errorSlip = "Error: $e";
        isLoadingSlip = false;
      });
    }
  }

  Future<void> fetchDeductions() async {
    String date = _dateController.text.trim();

    if (date.isEmpty) {
      setState(() {
        errorDeduction = "Please select a Date first";
      });
      return;
    }

    setState(() {
      isLoadingDeduction = true;
      errorDeduction = null;
      deductions = [];
    });

    final url = Uri.parse('http://portal.ci.lk:8070/sal/deduction?date=$date');

    try {
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          deductions = data;
          isLoadingDeduction = false;
        });
      } else {
        setState(() {
          errorDeduction =
              "Failed to fetch deductions (${response.statusCode})";
          isLoadingDeduction = false;
        });
      }
    } catch (e) {
      setState(() {
        errorDeduction = "Error: $e";
        isLoadingDeduction = false;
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
            // Salary Slip Card
            Card(
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Salary Slip",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _pinController,
                      obscureText: !_pinVisible,
                      decoration: InputDecoration(
                        labelText: "Enter PIN",
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _pinVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _pinVisible = !_pinVisible;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _dateController,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: "Select Date (yyyy-mm-dd)",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.date_range),
                      ),
                      onTap: () async {
                        // ✅ Clear previous displayed data
                        setState(() {
                          salarySlip = null;
                          deductions = [];
                          errorSlip = null;
                          errorDeduction = null;
                        });

                        // Show date picker
                        final DateTime? picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );

                        if (picked != null) {
                          setState(() {
                            _dateController.text =
                                "${picked.year}-${_twoDigits(picked.month)}-${_twoDigits(picked.day)}";
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoadingSlip ? null : fetchSalarySlip,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isLoadingSlip
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Check Salary Slip",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (errorSlip != null)
                      Text(
                        errorSlip!,
                        style: const TextStyle(color: Colors.red, fontSize: 14),
                      ),

                    if (salarySlip != null)
                      Card(
                        color: Colors.white,
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Name: ${salarySlip!['name'] ?? ''}"),
                              Text("Branch: ${salarySlip!['branch'] ?? ''}"),
                              Text("Department: ${salarySlip!['dpt'] ?? ''}"),
                              const Divider(),
                              Text("Basic Salary: Rs. ${salarySlip!['basic']}"),
                              Text(
                                "Allowances: Rs. ${salarySlip!['allowance']}",
                              ),
                              Text(
                                "Travelling: Rs. ${salarySlip!['travelling']}",
                              ),
                              const Divider(),
                              Text("Net Salary: Rs. ${salarySlip!['netsal']}"),
                              Text("EPF: Rs. ${salarySlip!['epff']}"),
                              Text("ETF: Rs. ${salarySlip!['etf']}"),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    const Center(
                      child: Text(
                        "*This detail is for internal reference only and not for official use",
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            Card(
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Deductions",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoadingDeduction ? null : fetchDeductions,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: isLoadingDeduction
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Check Deductions",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (errorDeduction != null)
                      Text(
                        errorDeduction!,
                        style: const TextStyle(color: Colors.red, fontSize: 14),
                      ),

                    if (deductions.isNotEmpty)
                      Column(
                        children: deductions.map((item) {
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 3,
                            child: ListTile(
                              leading: const Icon(
                                Icons.remove_circle,
                                color: Colors.redAccent,
                              ),
                              title: Text(item['name']),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Amount: Rs. ${item['amount']}"),
                                  Text("From: ${item['fromDate']}"),
                                  Text("To: ${item['toDate']}"),
                                  const Center(
                                    child: Text(
                                      "*This details are for internal reference only and not for official use",
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontSize: 12,
                                        fontStyle: FontStyle.italic,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
