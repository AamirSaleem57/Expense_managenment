import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/expense_entry.dart';

class PrefsService {
  static const String _keyUserName = 'user_name';
  static const String _keyTotalBudget = 'total_budget';
  static const String _keyIncomeSource = 'income_source';
  static const String _keyExpenses = 'expenses_list';

  // No init() needed – we call getInstance on the fly

  static Future<bool> hasUserData() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyUserName);
  }

  static Future<void> saveUserInfo({
    required String name,
    required double budget,
    required String source,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserName, name);
    await prefs.setDouble(_keyTotalBudget, budget);
    await prefs.setString(_keyIncomeSource, source);
  }

  static Future<Map<String, dynamic>> loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'userName': prefs.getString(_keyUserName) ?? '',
      'totalBudget': prefs.getDouble(_keyTotalBudget) ?? 0.0,
      'source': prefs.getString(_keyIncomeSource) ?? '',
    };
  }

  static Future<void> saveExpenses(List<ExpenseEntry> expenses) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> jsonList = expenses
        .map((e) => jsonEncode(e.toJson()))
        .toList();
    await prefs.setStringList(_keyExpenses, jsonList);
  }

  static Future<List<ExpenseEntry>> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList(_keyExpenses);
    if (jsonList == null) return [];
    return jsonList
        .map((json) => ExpenseEntry.fromJson(jsonDecode(json)))
        .toList();
  }

  static Future<double> loadBudget() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyTotalBudget) ?? 0.0;
  }

  static Future<void> addIncome(double amount) async {
    final prefs = await SharedPreferences.getInstance();
    double currentBudget = prefs.getDouble(_keyTotalBudget) ?? 0.0;
    await prefs.setDouble(_keyTotalBudget, currentBudget + amount);
  }

  static Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    // Small delay to ensure disk flush (same as before)
    await Future.delayed(const Duration(milliseconds: 50));
  }

  static Future<void> init() async {}
}
