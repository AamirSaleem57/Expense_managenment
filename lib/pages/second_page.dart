import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/expense_entry.dart';
import '../services/prefs_service.dart';
import 'reports_page.dart';
import 'settings_page.dart';
// import 'third_page.dart';

class SecondPage extends StatefulWidget {
  final String userName;
  final double totalBudget;
  final String source;
  final List<ExpenseEntry> initialExpenses;

  const SecondPage({
    super.key,
    required this.userName,
    required this.totalBudget,
    required this.source,
    required this.initialExpenses,
  });

  @override
  State<SecondPage> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<SecondPage> {
  late String userName;
  late double totalBudget;
  late String source;
  late List<ExpenseEntry> expenses;
  double totalExpense = 0.0;

  String selectedFilter = "Today";
  DateTime? customStartDate;
  DateTime? customEndDate;
  final TextEditingController _expenseAmountController =
      TextEditingController();
  final TextEditingController _expenseDescriptionController =
      TextEditingController();
  String _selectedCategory = "Food";
  final List<String> _categories = [
    "Food",
    "Transport",
    "Shopping",
    "Entertainment",
    "Bills",
    "Health",
    "Education",
    "Other",
  ];

  final ScrollController _scrollController = ScrollController();
  bool _showScrollTopButton = false;

  bool _hasShownNearLimitAlert = false;
  bool _hasShownExceedAlert = false;

  @override
  void initState() {
    super.initState();
    userName = widget.userName;
    totalBudget = widget.totalBudget;
    source = widget.source;
    expenses = List.from(widget.initialExpenses);
    totalExpense = expenses.fold(0, (sum, e) => sum + e.amount);
    _scrollController.addListener(() {
      final show =
          _scrollController.hasClients &&
          _scrollController.position.pixels > 200;
      if (_showScrollTopButton != show)
        setState(() => _showScrollTopButton = show);
    });
    _checkBudgetAlerts();
  }

  void _checkBudgetAlerts() {
    if (totalBudget <= 0) return;
    final percent = totalExpense / totalBudget;
    if (totalExpense >= totalBudget) {
      if (!_hasShownExceedAlert) {
        _hasShownExceedAlert = true;
        _showBudgetAlert(
          'Budget Exceeded! You have spent more than your budget.',
          isError: true,
        );
      }
    } else if (percent >= 0.9) {
      if (!_hasShownNearLimitAlert) {
        _hasShownNearLimitAlert = true;
        _showBudgetAlert(
          'Warning: You have used 90% of your budget!',
          isError: false,
        );
      }
    } else {
      _hasShownNearLimitAlert = false;
      _hasShownExceedAlert = false;
    }
  }

  void _showBudgetAlert(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? const Color(0xFFEF4444)
            : const Color(0xFFF59E0B),
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveExpenses() async {
    await PrefsService.saveExpenses(expenses);
    _checkBudgetAlerts();
  }

  void _addExpense() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateBottom) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Add New Expense',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _expenseDescriptionController,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _expenseAmountController,
                    decoration: InputDecoration(
                      labelText: 'Amount (Rs.)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) =>
                        setStateBottom(() => _selectedCategory = v!),
                    decoration: InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final desc = _expenseDescriptionController.text.trim();
                        final amtTxt = _expenseAmountController.text.trim();
                        if (desc.isEmpty || amtTxt.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Fill all fields'),
                              backgroundColor: Color(0xFFEF4444),
                            ),
                          );
                          return;
                        }
                        final amount = double.tryParse(amtTxt);
                        if (amount == null || amount <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Valid amount needed'),
                              backgroundColor: Color(0xFFEF4444),
                            ),
                          );
                          return;
                        }
                        if (amount > (totalBudget - totalExpense)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Insufficient balance! Remaining: Rs. ${(totalBudget - totalExpense).toStringAsFixed(0)}',
                              ),
                              backgroundColor: Color(0xFFEF4444),
                            ),
                          );
                          return;
                        }
                        setState(() {
                          expenses.add(
                            ExpenseEntry(
                              description: desc,
                              amount: amount,
                              date: DateTime.now(),
                              category: _selectedCategory,
                            ),
                          );
                          totalExpense = expenses.fold(
                            0,
                            (s, e) => s + e.amount,
                          );
                        });
                        await _saveExpenses();
                        _expenseDescriptionController.clear();
                        _expenseAmountController.clear();
                        Navigator.pop(context);
                        _scrollToBottom();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Add Expense',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _editExpense(int index) {
    final expense = expenses[index];
    final descCtrl = TextEditingController(text: expense.description);
    final amtCtrl = TextEditingController(text: expense.amount.toString());
    String newCategory = expense.category;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateBottom) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Edit Expense',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descCtrl,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: amtCtrl,
                    decoration: InputDecoration(
                      labelText: 'Amount',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: newCategory,
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setStateBottom(() => newCategory = v!),
                    decoration: InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      final newDesc = descCtrl.text.trim();
                      final newAmt = double.tryParse(amtCtrl.text.trim());
                      if (newDesc.isEmpty || newAmt == null || newAmt <= 0)
                        return;
                      final oldAmount = expense.amount;
                      final budgetEffect = newAmt - oldAmount;
                      if (totalExpense + budgetEffect > totalBudget) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Budget exceeded'),
                            backgroundColor: Color(0xFFEF4444),
                          ),
                        );
                        return;
                      }
                      setState(() {
                        expenses[index] = ExpenseEntry(
                          description: newDesc,
                          amount: newAmt,
                          date: expense.date,
                          category: newCategory,
                        );
                        totalExpense = expenses.fold(0, (s, e) => s + e.amount);
                      });
                      await _saveExpenses();
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6366F1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save Changes',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _deleteExpense(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Expense',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
        content: const Text(
          'Are you sure you want to delete this expense? This action cannot be undone.',
          style: TextStyle(color: Color(0xFF64748B)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFEF4444),
            ),
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        expenses.removeAt(index);
        totalExpense = expenses.fold(0, (s, e) => s + e.amount);
      });
      await _saveExpenses();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expense deleted'),
          backgroundColor: Color(0xFF10B981),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  // Fixed: "Last month" shows previous full calendar month
  List<ExpenseEntry> getFilteredExpenses() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return expenses.where((e) {
      final expenseDate = DateTime(e.date.year, e.date.month, e.date.day);

      switch (selectedFilter) {
        case "Today":
          return expenseDate == today;
        case "Yesterday":
          return expenseDate == today.subtract(const Duration(days: 1));
        case "Last 7 days":
          final sevenDaysAgo = today.subtract(const Duration(days: 7));
          return expenseDate.isAfter(sevenDaysAgo) &&
              expenseDate.isBefore(today.add(const Duration(days: 1)));
        case "Last month":
          final firstDayCurrentMonth = DateTime(now.year, now.month, 1);
          final firstDayLastMonth = DateTime(now.year, now.month - 1, 1);
          final lastDayLastMonth = firstDayCurrentMonth.subtract(
            const Duration(days: 1),
          );
          return expenseDate.isAfter(
                firstDayLastMonth.subtract(const Duration(days: 1)),
              ) &&
              expenseDate.isBefore(
                lastDayLastMonth.add(const Duration(days: 1)),
              );
        case "Custom":
          if (customStartDate != null && customEndDate != null) {
            final start = DateTime(
              customStartDate!.year,
              customStartDate!.month,
              customStartDate!.day,
            );
            final end = DateTime(
              customEndDate!.year,
              customEndDate!.month,
              customEndDate!.day,
            );
            return expenseDate.isAfter(
                  start.subtract(const Duration(days: 1)),
                ) &&
                expenseDate.isBefore(end.add(const Duration(days: 1)));
          }
          return true;
        default:
          return true;
      }
    }).toList();
  }

  void _scrollToTop() => _scrollController.animateTo(
    0,
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeInOut,
  );
  void _scrollToBottom() => _scrollController.animateTo(
    _scrollController.position.maxScrollExtent,
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeInOut,
  );

  String _getFilterTitle() {
    if (selectedFilter == "Custom") {
      if (customStartDate != null && customEndDate != null) {
        return '${DateFormat('dd MMM').format(customStartDate!)} - ${DateFormat('dd MMM').format(customEndDate!)}';
      }
      return 'Custom Range';
    }
    return selectedFilter;
  }

  Color _getChartColor() {
    if (totalBudget <= 0) return const Color(0xFF6366F1);
    final percent = totalExpense / totalBudget;
    if (totalExpense >= totalBudget) return const Color(0xFFEF4444);
    if (percent >= 0.9) return const Color(0xFFF59E0B);
    return const Color(0xFF6366F1);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = getFilteredExpenses();
    final remaining = totalBudget - totalExpense;
    final percent = totalBudget > 0
        ? (totalExpense / totalBudget).clamp(0.0, 1.0)
        : 0.0;
    final chartColor = _getChartColor();
    final isBudgetExceeded = totalExpense >= totalBudget;
    final isNearLimit =
        !isBudgetExceeded &&
        totalBudget > 0 &&
        (totalExpense / totalBudget) >= 0.9;

    double filteredTotal = filtered.fold(0, (s, e) => s + e.amount);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Expenses',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF6366F1),
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              source,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
          IconButton(
            onPressed: () => _showDetailsModal(),
            icon: const Icon(Icons.info_outline, color: Colors.white),
          ),
          IconButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReportsPage()),
            ),
            icon: const Icon(Icons.pie_chart, color: Colors.white),
          ),
          // ---------- UPDATED SETTINGS BUTTON WITH PROFILE REFRESH ----------
          IconButton(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsPage(
                    onDataReset: () {
                      setState(() {
                        totalExpense = 0;
                        expenses.clear();
                      });
                      _saveExpenses();
                    },
                  ),
                ),
              );
              if (result == true) {
                final updatedInfo = await PrefsService.loadUserInfo();
                setState(() {
                  userName = updatedInfo['userName'];
                  totalBudget = updatedInfo['totalBudget'];
                  source = updatedInfo['source'];
                });
                // Re-check budget alerts because budget may have changed
                _checkBudgetAlerts();
              }
            },
            icon: const Icon(Icons.settings, color: Colors.white),
          ),
        ],
      ),
      body: Column(
        children: [
          if (isBudgetExceeded)
            Container(
              width: double.infinity,
              color: const Color(0xFFEF4444),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: const Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Budget Exceeded! Reduce your expenses.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (isNearLimit)
            Container(
              width: double.infinity,
              color: const Color(0xFFF59E0B),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Warning: You have used 90% of your budget.',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Container(
            width: double.infinity,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth < 400) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Welcome $userName',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Budget: Rs. ${NumberFormat('#,###').format(totalBudget)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        );
                      } else {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Welcome $userName',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              'Budget: Rs. ${NumberFormat('#,###').format(totalBudget)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ],
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      SizedBox(
                        width: 100,
                        height: 100,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              painter: _CircularChartPainter(
                                percent,
                                Colors.grey.shade200,
                                chartColor,
                              ),
                              size: const Size(100, 100),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${(percent * 100).toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                                const Text(
                                  'Spent',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoChip(
                            'Remaining',
                            remaining,
                            const Color(0xFF10B981),
                          ),
                          const SizedBox(height: 8),
                          _infoChip(
                            'Expense',
                            totalExpense,
                            isBudgetExceeded
                                ? const Color(0xFFEF4444)
                                : const Color(0xFFF59E0B),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  _buildFilterRow(),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildSummaryCard(_getFilterTitle(), filteredTotal),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: InkWell(
                      onTap: _addExpense,
                      borderRadius: BorderRadius.circular(40),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6366F1),
                          borderRadius: BorderRadius.circular(40),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Click to Enter Your Expense',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(width: 12),
                            Icon(Icons.add, color: Colors.white),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  filtered.isEmpty
                      ? SizedBox(
                          height: 200,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.receipt_long,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'No expenses',
                                  style: TextStyle(color: Color(0xFF64748B)),
                                ),
                                TextButton(
                                  onPressed: _addExpense,
                                  child: const Text(
                                    'Add one',
                                    style: TextStyle(color: Color(0xFF6366F1)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final e = filtered[i];
                            final idx = expenses.indexOf(e);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 16,
                                ),
                                title: Text(
                                  e.description,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1E293B),
                                  ),
                                  softWrap: true,
                                  overflow: TextOverflow.visible,
                                ),
                                subtitle: Text(
                                  '${DateFormat('dd MMM yyyy, hh:mm a').format(e.date)} • ${e.category}',
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                  ),
                                  softWrap: true,
                                ),
                                isThreeLine: true,
                                trailing: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Rs. ${NumberFormat('#,###').format(e.amount)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFFF59E0B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit,
                                            size: 18,
                                            color: Color(0xFF64748B),
                                          ),
                                          onPressed: () => _editExpense(idx),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: Color(0xFFEF4444),
                                          ),
                                          onPressed: () => _deleteExpense(idx),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _showScrollTopButton
          ? FloatingActionButton.small(
              onPressed: _scrollToTop,
              backgroundColor: const Color(0xFF6366F1),
              child: const Icon(Icons.arrow_upward, color: Colors.white),
            )
          : null,
    );
  }

  Widget _infoChip(String label, double amount, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(width: 8),
        Text(
          'Rs. ${NumberFormat('#,###').format(amount)}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    ),
  );

  Widget _buildFilterRow() => SizedBox(
    height: 45,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: ["Today", "Yesterday", "Last 7 days", "Last month", "Custom"]
          .map(
            (f) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(f),
                selected: selectedFilter == f,
                selectedColor: const Color(0xFF6366F1),
                backgroundColor: Colors.white,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(
                  color: selectedFilter == f
                      ? Colors.white
                      : const Color(0xFF1E293B),
                ),
                onSelected: (s) async {
                  if (s) {
                    if (f == "Custom") {
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null)
                        setState(() {
                          customStartDate = picked.start;
                          customEndDate = picked.end;
                          selectedFilter = "Custom";
                        });
                    } else
                      setState(() => selectedFilter = f);
                  }
                },
              ),
            ),
          )
          .toList(),
    ),
  );

  Widget _buildSummaryCard(String title, double total) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      ),
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF6366F1).withOpacity(0.3),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 4),
            const Text(
              'Total Expense',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
        Text(
          'Rs. ${NumberFormat('#,###').format(total)}',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    ),
  );

  void _showDetailsModal() => showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Details',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet),
            title: const Text('Total Budget'),
            trailing: Text('Rs. ${NumberFormat('#,###').format(totalBudget)}'),
          ),
          ListTile(
            leading: const Icon(Icons.shopping_cart),
            title: const Text('Total Expense'),
            trailing: Text(
              'Rs. ${NumberFormat('#,###').format(totalExpense)}',
              style: const TextStyle(color: Color(0xFFF59E0B)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.account_balance),
            title: const Text('Remaining'),
            trailing: Text(
              'Rs. ${NumberFormat('#,###').format(totalBudget - totalExpense)}',
              style: const TextStyle(color: Color(0xFF10B981)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.receipt),
            title: const Text('Transactions'),
            trailing: Text('${expenses.length}'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Close', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

class _CircularChartPainter extends CustomPainter {
  final double percent;
  final Color bg;
  final Color fg;
  _CircularChartPainter(this.percent, this.bg, this.fg);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final paint = Paint()
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    paint.color = bg;
    canvas.drawCircle(center, radius, paint);
    paint.color = fg;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      (percent * 2 * pi).clamp(0.0, 2 * pi),
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
