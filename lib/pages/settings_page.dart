import 'dart:io';
import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../services/prefs_service.dart';
import '../models/expense_entry.dart';

class SettingsPage extends StatefulWidget {
  final VoidCallback onDataReset;
  const SettingsPage({super.key, required this.onDataReset});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF6366F1),
        centerTitle: true,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Edit Profile
                  ListTile(
                    leading: const Icon(Icons.person, color: Color(0xFF6366F1)),
                    title: const Text(
                      'Edit Profile',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: const Text('Change name, income or source'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _showEditProfileDialog(context),
                  ),
                  const Divider(height: 1),
                  // Export CSV
                  ListTile(
                    leading: const Icon(
                      Icons.download,
                      color: Color(0xFF6366F1),
                    ),
                    title: const Text(
                      'Export Expenses as CSV',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: const Text('Share your expense report'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () async {
                      final expenses = await PrefsService.loadExpenses();
                      if (expenses.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('No expenses to export'),
                            backgroundColor: Color(0xFFEF4444),
                          ),
                        );
                        return;
                      }
                      List<List<dynamic>> rows = [
                        ["Description", "Amount", "Date", "Category"],
                      ];
                      for (var e in expenses) {
                        rows.add([
                          e.description,
                          e.amount,
                          e.date.toString(),
                          e.category,
                        ]);
                      }
                      String csv = const ListToCsvConverter().convert(rows);
                      final dir = await getTemporaryDirectory();
                      final file = await File(
                        '${dir.path}/expenses.csv',
                      ).create();
                      await file.writeAsString(csv);
                      await Share.shareXFiles([
                        XFile(file.path),
                      ], text: 'Expense Report');
                    },
                  ),
                  const Divider(height: 1),
                  // Reset All Data
                  ListTile(
                    leading: const Icon(
                      Icons.delete_forever,
                      color: Color(0xFFEF4444),
                    ),
                    title: const Text(
                      'Reset All Data',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    subtitle: const Text('Clear all expenses and settings'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          title: const Text(
                            'Reset Data?',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          content: const Text(
                            'All expenses and user info will be lost. This action cannot be undone.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                              ),
                              child: const Text('Reset'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await PrefsService.clearAllData();
                        widget.onDataReset();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('All data cleared'),
                            backgroundColor: Color(0xFF10B981),
                          ),
                        );
                        Navigator.popUntil(context, (route) => route.isFirst);
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context) async {
    // Load current user data and total expenses
    final userInfo = await PrefsService.loadUserInfo();
    final currentExpenses = await PrefsService.loadExpenses();
    final totalExpense = currentExpenses.fold(0.0, (sum, e) => sum + e.amount);

    final nameCtrl = TextEditingController(text: userInfo['userName']);
    final budgetCtrl = TextEditingController(
      text: userInfo['totalBudget'].toString(),
    );
    String? selectedSource = userInfo['source'];
    final sources = ["Salary", "Business", "Freelancing", "Student"];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: budgetCtrl,
                decoration: const InputDecoration(
                  labelText: 'Monthly Income',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedSource,
                items: sources
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => selectedSource = v,
                decoration: const InputDecoration(
                  labelText: 'Income Source',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = nameCtrl.text.trim();
              final newBudget = double.tryParse(budgetCtrl.text.trim());

              if (newName.isEmpty ||
                  newBudget == null ||
                  newBudget <= 0 ||
                  selectedSource == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please fill all fields correctly'),
                    backgroundColor: Color(0xFFEF4444),
                  ),
                );
                return;
              }

              // 🔥 VALIDATION: prevent budget lower than current total expenses
              if (newBudget < totalExpense) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Budget cannot be less than your total expenses (₹${totalExpense.toStringAsFixed(2)}).',
                    ),
                    backgroundColor: Color(0xFFEF4444),
                    duration: const Duration(seconds: 4),
                  ),
                );
                return;
              }

              // Save valid profile
              await PrefsService.saveUserInfo(
                name: newName,
                budget: newBudget,
                source: selectedSource!,
              );
              if (mounted) {
                Navigator.pop(context, true); // signal success
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile updated'),
                  backgroundColor: Color(0xFF10B981),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
            ),
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
