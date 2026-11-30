import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/formatters.dart';
import 'data/database_service.dart';

class DateRangePeriod {
  const DateRangePeriod(this.start, this.end);
  final DateTime start;
  final DateTime end;
}

class AppController extends ChangeNotifier {
  AppController(this.db);
  final DatabaseService db;

  bool ready = false;
  bool isDark = false;
  bool onboardingDone = false;
  bool hideBalance = false;
  String userName = 'Pengguna';

  DateTime budgetPeriodStart = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime budgetPeriodEnd = DateTime(DateTime.now().year, DateTime.now().month + 1, 0);
  String? surplusGoalId;

  List> wallets = [];
  List> transactions = [];
  List> categories = [];
  List> expenseCategories = [];
  List> budgets = [];
  List> goals = [];
  List> periodEvaluations = [];
  List> expenseByCategory = [];
  Map<String, int> summary = {'income': 0, 'expense': 0, 'net': 0};

  int get totalBalance => wallets.fold<int>(0, (sum, wallet) => sum + ((wallet['balance'] as num?)?.toInt() ?? 0));

  String get budgetPeriodKey => periodKeyFor(budgetPeriodStart, budgetPeriodEnd);
  String get budgetPeriodLabel => formatPeriodRange(budgetPeriodStart, budgetPeriodEnd);

  DateRangePeriod get nextBudgetPeriod => advanceOnePeriod(budgetPeriodStart, budgetPeriodEnd);
  String get nextBudgetPeriodLabel {
    final next = nextBudgetPeriod;
    return formatPeriodRange(next.start, next.end);
  }

  int get budgetPeriodTotalDays => budgetPeriodEnd.difference(budgetPeriodStart).inDays + 1;

  int get budgetPeriodRemainingDays {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (today.isBefore(budgetPeriodStart)) return budgetPeriodTotalDays;
    if (today.isAfter(budgetPeriodEnd)) return 0;
    return budgetPeriodEnd.difference(today).inDays + 1;
  }

  int get totalBudgetLimit => budgets.fold<int>(0, (sum, b) => sum + ((b['amount'] as num?)?.toInt() ?? 0));
  int get totalBudgetSpent => budgets.fold<int>(0, (sum, b) => sum + ((b['spent'] as num?)?.toInt() ?? 0));

  static String periodKeyFor(DateTime start, DateTime end) {
    String fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return '${fmt(start)}_${fmt(end)}';
  }

  static String formatShortDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  static String formatPeriodRange(DateTime start, DateTime end) {
    return '${formatShortDate(start)} - ${formatShortDate(end)}';
  }

  static int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  static DateRangePeriod advanceOnePeriod(DateTime start, DateTime end) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final span = e.difference(s).inDays + 1;

    final isFullCalendarMonth =
        s.day == 1 && s.year == e.year && s.month == e.month && e.day == _daysInMonth(e.year, e.month);
    if (isFullCalendarMonth) {
      final nextStart = DateTime(s.year, s.month + 1, 1);
      final nextEnd = DateTime(nextStart.year, nextStart.month + 1, 0);
      return DateRangePeriod(nextStart, nextEnd);
    }

    if (span >= 27 && span <= 32) {
      final nextStartBase = DateTime(s.year, s.month + 1, 1);
      final maxStartDay = _daysInMonth(nextStartBase.year, nextStartBase.month);
      final nextStart = DateTime(nextStartBase.year, nextStartBase.month, s.day > maxStartDay ? maxStartDay : s.day);

      final nextEndBase = DateTime(e.year, e.month + 1, 1);
      final maxEndDay = _daysInMonth(nextEndBase.year, nextEndBase.month);
      final nextEnd = DateTime(nextEndBase.year, nextEndBase.month, e.day > maxEndDay ? maxEndDay : e.day);
      return DateRangePeriod(nextStart, nextEnd);
    }

    final nextStart = e.add(const Duration(days: 1));
    final nextEnd = nextStart.add(Duration(days: span - 1));
    return DateRangePeriod(nextStart, nextEnd);
  }

  Future<String> _settleCompletedPeriod(DateTime start, DateTime end, SharedPreferencesAsync prefs) async {
    final key = periodKeyFor(start, end);
    final label = formatPeriodRange(start, end);
    final settledPrefKey = 'settled_period_$key';
    final alreadySettled = await prefs.getBool(settledPrefKey) ?? false;
    if (alreadySettled) {
      return 'Periode $label sudah dievaluasi sebelumnya.';
    }

    final periodBudgets = await db.getBudgetsForRange(periodKey: key, start: start, end: end);
    if (periodBudgets.isEmpty) {
      await prefs.setBool(settledKeySafe(key), true);
      return 'Periode $label selesai (belum ada anggaran yang diatur).';
    }

    var totalLimit = 0;
    var totalSpent = 0;
    final overItems = <String>[];

    for (final b in periodBudgets) {
      final limit = (b['amount'] as num?)?.toInt() ?? 0;
      final spent = (b['spent'] as num?)?.toInt() ?? 0;
      final catName = b['category_name'] as String? ?? 'Kategori';
      totalLimit += limit;
      totalSpent += spent;
      if (spent > limit) {
        overItems.add('$catName (lebih ${rupiah(spent - limit)})');
      }
    }

    final diff = totalLimit - totalSpent;
    var savedToGoal = 0;
    String? goalName;
    String evaluationNote;

    if (diff > 0) {
      savedToGoal = diff;
      goalName = await db.addSurplusToSavingsGoal(
        surplusAmount: diff,
        preferredGoalId: surplusGoalId,
      );
      if (overItems.isEmpty) {
        evaluationNote =
            'Surplus ${rupiah(diff)} dari batas ${rupiah(totalLimit)}. Sisa anggaran otomatis masuk ke tabungan "$goalName".';
      } else {
        evaluationNote =
            'Total surplus ${rupiah(diff)} masuk ke tabungan "$goalName", namun kategori berikut melewati batas: ${overItems.join(', ')}.';
      }
    } else if (diff == 0) {
      evaluationNote = overItems.isEmpty
          ? 'Pengeluaran tepat sesuai batas anggaran ${rupiah(totalLimit)}.'
          : 'Total pengeluaran pas ${rupiah(totalLimit)}, namun ada kategori yang melebihi batas: ${overItems.join(', ')}.';
    } else {
      final deficit = -diff;
      final detailOver = overItems.isEmpty
          ? 'Total pengeluaran melebihi anggaran.'
          : 'Kategori yang membengkak: ${overItems.join(', ')}.';
      evaluationNote =
          'Anggaran minus ${rupiah(deficit)} (terpakai ${rupiah(totalSpent)} dari ${rupiah(totalLimit)}). $detailOver Evaluasi: kurangi pos boros atau sesuaikan batas periode berikutnya.';
    }

    await db.addPeriodEvaluation(
      periodKey: key,
      periodLabel: label,
      totalLimit: totalLimit,
      totalSpent: totalSpent,
      diffAmount: diff,
      savedToGoal: savedToGoal,
      goalName: goalName,
      overCategories: overItems.isEmpty ? null : overItems.join(', '),
      evaluationNote: evaluationNote,
    );

    await prefs.setBool(settledKeySafe(key), true);
    return evaluationNote;
  }

  static String settledKeySafe(String periodKey) => 'settled_period_$periodKey';

  Future<void> _syncBudgetPeriod(SharedPreferencesAsync prefs) async {
    final startStr = await prefs.getString('budget_period_start');
    final endStr = await prefs.getString('budget_period_end');
    surplusGoalId = await prefs.getString('surplus_goal_id');

    DateTime start;
    DateTime end;
    if (startStr != null && endStr != null) {
      final parsedStart = DateTime.tryParse(startStr);
      final parsedEnd = DateTime.tryParse(endStr);
      if (parsedStart != null && parsedEnd != null && !parsedEnd.isBefore(parsedStart)) {
        start = DateTime(parsedStart.year, parsedStart.month, parsedStart.day);
        end = DateTime(parsedEnd.year, parsedEnd.month, parsedEnd.day);
      } else {
        final now = DateTime.now();
        start = DateTime(now.year, now.month, 1);
        end = DateTime(now.year, now.month + 1, 0);
      }
    } else {
      final now = DateTime.now();
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0);
      final legacyMonthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      await db.copyBudgetsIfEmpty(fromPeriodKey: legacyMonthKey, toPeriodKey: periodKeyFor(start, end));
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var rolledOver = false;

    while (today.isAfter(end)) {
      await _settleCompletedPeriod(start, end, prefs);
      final oldKey = periodKeyFor(start, end);
      final next = advanceOnePeriod(start, end);
      final newKey = periodKeyFor(next.start, next.end);
      await db.copyBudgetsIfEmpty(fromPeriodKey: oldKey, toPeriodKey: newKey);
      start = next.start;
      end = next.end;
      rolledOver = true;
    }

    budgetPeriodStart = start;
    budgetPeriodEnd = end;

    if (rolledOver || startStr == null || endStr == null) {
      await prefs.setString('budget_period_start', start.toIso8601String());
      await prefs.setString('budget_period_end', end.toIso8601String());
    }
  }

  Future<String> closeCurrentPeriodNow() async {
    final prefs = SharedPreferencesAsync();
    final oldStart = budgetPeriodStart;
    final oldEnd = budgetPeriodEnd;
    final oldKey = periodKeyFor(oldStart, oldEnd);

    final resultMessage = await _settleCompletedPeriod(oldStart, oldEnd, prefs);
    final next = advanceOnePeriod(oldStart, oldEnd);
    final newKey = periodKeyFor(next.start, next.end);
    await db.copyBudgetsIfEmpty(fromPeriodKey: oldKey, toPeriodKey: newKey);

    budgetPeriodStart = next.start;
    budgetPeriodEnd = next.end;
    await prefs.setString('budget_period_start', next.start.toIso8601String());
    await prefs.setString('budget_period_end', next.end.toIso8601String());
    await refresh();
    return resultMessage;
  }

  Future<void> setBudgetPeriod(DateTime start, DateTime end) async {
    final normalizedStart = DateTime(start.year, start.month, start.day);
    final normalizedEnd = DateTime(end.year, end.month, end.day);
    if (normalizedEnd.isBefore(normalizedStart)) return;

    final oldKey = budgetPeriodKey;
    final newKey = periodKeyFor(normalizedStart, normalizedEnd);
    await db.copyBudgetsIfEmpty(fromPeriodKey: oldKey, toPeriodKey: newKey);

    budgetPeriodStart = normalizedStart;
    budgetPeriodEnd = normalizedEnd;

    final prefs = SharedPreferencesAsync();
    await prefs.setString('budget_period_start', normalizedStart.toIso8601String());
    await prefs.setString('budget_period_end', normalizedEnd.toIso8601String());
    await refresh();
  }

  Future<void> setSurplusGoalId(String? goalId) async {
    surplusGoalId = (goalId == null || goalId.isEmpty) ? null : goalId;
    final prefs = SharedPreferencesAsync();
    if (surplusGoalId == null) {
      await prefs.remove('surplus_goal_id');
    } else {
      await prefs.setString('surplus_goal_id', surplusGoalId!);
    }
    notifyListeners();
  }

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
    final prefs = SharedPreferencesAsync();
    await _syncBudgetPeriod(prefs);

    wallets = await db.getWallets();
    transactions = await db.getTransactions(limit: 1000);
    categories = await db.getCategories();
    expenseCategories = await db.getCategories(type: 'expense');

    final rangeSummary = await db.getRangeSummary(start: budgetPeriodStart, end: budgetPeriodEnd);
    summary = {
      'income': (rangeSummary['income'] as num?)?.toInt() ?? 0,
      'expense': (rangeSummary['expense'] as num?)?.toInt() ?? 0,
      'net': (rangeSummary['net'] as num?)?.toInt() ?? 0,
    };

    budgets = await db.getBudgetsForRange(
      periodKey: budgetPeriodKey,
      start: budgetPeriodStart,
      end: budgetPeriodEnd,
    );
    goals = await db.getGoals();
    periodEvaluations = await db.getPeriodEvaluations();
    expenseByCategory = await db.getExpenseByCategoryRange(start: budgetPeriodStart, end: budgetPeriodEnd);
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
