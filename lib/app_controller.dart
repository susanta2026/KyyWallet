import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/database_service.dart';

class AppController extends ChangeNotifier {
  AppController(this.db);
  final DatabaseService db;

  bool ready = false;
  bool isDark = false;
  bool onboardingDone = false;
  bool hideBalance = false;
  String userName = 'Pengguna';
  List<Map<String, Object?>> wallets = [];
  List<Map<String, Object?>> transactions = [];
  List<Map<String, Object?>> categories = [];
  List<Map<String, Object?>> expenseCategories = [];
  List<Map<String, Object?>> budgets = [];
  List<Map<String, Object?>> goals = [];
  List<Map<String, Object?>> expenseByCategory = [];
  Map<String, int> summary = {'income': 0, 'expense': 0, 'net': 0};

  int get totalBalance => wallets.fold<int>(0, (sum, wallet) => sum + ((wallet['balance'] as num?)?.toInt() ?? 0));

  Future<void> initialize() async {
    final prefs = SharedPreferencesAsync();
    isDark = await prefs.getBool('is_dark') ?? false;
    onboardingDone = await prefs.getBool('onboarding_done') ?? false;
    hideBalance = await prefs.getBool('hide_balance') ?? false;
    userName = await prefs.getString('user_name') ?? 'Pengguna';
    await refresh();
    ready = true;
    notifyListeners();
  }

  Future<void> refresh() async {
    wallets = await db.getWallets();
    transactions = await db.getTransactions(limit: 1000);
    categories = await db.getCategories();
    expenseCategories = await db.getCategories(type: 'expense');
    summary = await db.getMonthSummary();
    budgets = await db.getBudgets();
    goals = await db.getGoals();
    expenseByCategory = await db.getExpenseByCategory();
    notifyListeners();
  }

  Future<void> setTheme(bool value) async {
    isDark = value;
    final prefs = SharedPreferencesAsync();
    await prefs.setBool('is_dark', value);
    notifyListeners();
  }

  Future<void> setHideBalance(bool value) async {
    hideBalance = value;
    final prefs = SharedPreferencesAsync();
    await prefs.setBool('hide_balance', value);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    onboardingDone = true;
    final prefs = SharedPreferencesAsync();
    await prefs.setBool('onboarding_done', true);
    notifyListeners();
  }

  Future<void> setUserName(String value) async {
    userName = value.trim().isEmpty ? 'Pengguna' : value.trim();
    final prefs = SharedPreferencesAsync();
    await prefs.setString('user_name', userName);
    notifyListeners();
  }
}
