import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbPath = await getDatabasesPath();
    _database = await openDatabase(
      p.join(dbPath, 'kyywallet.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE wallets (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            institution TEXT,
            opening_balance INTEGER NOT NULL DEFAULT 0,
            allow_negative INTEGER NOT NULL DEFAULT 0,
            icon TEXT NOT NULL DEFAULT 'wallet',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            icon TEXT NOT NULL DEFAULT 'category',
            color TEXT NOT NULL DEFAULT '#C6A66B',
            is_default INTEGER NOT NULL DEFAULT 0,
            is_active INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            category_id TEXT,
            wallet_id TEXT,
            source_wallet_id TEXT,
            destination_wallet_id TEXT,
            transaction_date TEXT NOT NULL,
            note TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE budgets (
            id TEXT PRIMARY KEY,
            category_id TEXT NOT NULL,
            amount INTEGER NOT NULL,
            month TEXT NOT NULL,
            created_at TEXT NOT NULL,
            UNIQUE(category_id, month)
          )
        ''');
        await db.execute('''
          CREATE TABLE savings_goals (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            target_amount INTEGER NOT NULL,
            saved_amount INTEGER NOT NULL DEFAULT 0,
            deadline TEXT,
            created_at TEXT NOT NULL
          )
        ''');
        await _createEvaluationsTable(db);
        await db.execute('CREATE INDEX idx_transactions_date ON transactions(transaction_date)');
        await db.execute('CREATE INDEX idx_transactions_wallet ON transactions(wallet_id)');
        await _seedCategories(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createEvaluationsTable(db);
        }
      },
    );
    return _database!;
  }

  Future<void> _createEvaluationsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS period_evaluations (
        id TEXT PRIMARY KEY,
        period_key TEXT UNIQUE,
        period_label TEXT NOT NULL,
        total_limit INTEGER NOT NULL,
        total_spent INTEGER NOT NULL,
        diff_amount INTEGER NOT NULL,
        saved_to_goal INTEGER NOT NULL DEFAULT 0,
        goal_name TEXT,
        over_categories TEXT,
        evaluation_note TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _seedCategories(DatabaseExecutor db) async {
    const income = [
      ['income_salary', 'Gaji', 'work', '#159A76'],
      ['income_business', 'Bisnis', 'store', '#159A76'],
      ['income_bonus', 'Bonus', 'redeem', '#159A76'],
      ['income_gift', 'Hadiah', 'card_giftcard', '#159A76'],
      ['income_other', 'Lainnya', 'payments', '#159A76'],
    ];
    const expense = [
      ['expense_food', 'Makanan', 'restaurant', '#D85C65'],
      ['expense_transport', 'Transportasi', 'directions_car', '#D85C65'],
      ['expense_shopping', 'Belanja', 'shopping_bag', '#D85C65'],
      ['expense_bills', 'Tagihan', 'receipt_long', '#D85C65'],
      ['expense_entertainment', 'Hiburan', 'movie', '#D85C65'],
      ['expense_health', 'Kesehatan', 'medical_services', '#D85C65'],
      ['expense_education', 'Pendidikan', 'school', '#D85C65'],
      ['expense_home', 'Rumah Tangga', 'home', '#D85C65'],
      ['expense_other', 'Lainnya', 'category', '#D85C65'],
    ];
    for (final row in [...income, ...expense]) {
      await db.insert(
        'categories',
        {
          'id': row[0],
          'name': row[1],
          'type': row[0].startsWith('income') ? 'income' : 'expense',
          'icon': row[2],
          'color': row[3],
          'is_default': 1,
          'is_active': 1,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  String _id() => DateTime.now().microsecondsSinceEpoch.toString();
  String _now() => DateTime.now().toIso8601String();

  Future<List>> getWallets() async {
    final db = await database;
    return db.rawQuery('''
      SELECT w.*,
        w.opening_balance
        + COALESCE((SELECT SUM(t.amount) FROM transactions t WHERE t.type='income' AND t.wallet_id=w.id), 0)
        - COALESCE((SELECT SUM(t.amount) FROM transactions t WHERE t.type='expense' AND t.wallet_id=w.id), 0)
        + COALESCE((SELECT SUM(t.amount) FROM transactions t WHERE t.type='transfer' AND t.destination_wallet_id=w.id), 0)
        - COALESCE((SELECT SUM(t.amount) FROM transactions t WHERE t.type='transfer' AND t.source_wallet_id=w.id), 0)
        AS balance
      FROM wallets w WHERE w.is_active=1 ORDER BY w.created_at DESC
    ''');
  }

  Future<List>> getAllWallets() async {
    final db = await database;
    return db.query('wallets', orderBy: 'created_at DESC');
  }

  Future<int> addWallet({
    required String name,
    required String type,
    String? institution,
    required int openingBalance,
  }) async {
    final db = await database;
    return db.insert('wallets', {
      'id': _id(),
      'name': name.trim(),
      'type': type,
      'institution': institution?.trim(),
      'opening_balance': openingBalance,
      'allow_negative': 0,
      'icon': type == 'cash' ? 'wallet' : (type == 'bank' ? 'account_balance' : 'smartphone'),
      'is_active': 1,
      'created_at': _now(),
    });
  }

  Future<void> updateWallet(Map<String, Object?> wallet) async {
    final db = await database;
    await db.update('wallets', wallet, where: 'id=?', whereArgs: [wallet['id']]);
  }

  Future<void> deactivateWallet(String id) async {
    final db = await database;
    await db.update('wallets', {'is_active': 0}, where: 'id=?', whereArgs: [id]);
  }

  Future<List>> getCategories({String? type}) async {
    final db = await database;
    if (type == null) {
      return db.query('categories', where: 'is_active=1', orderBy: 'name');
    }
    return db.query('categories', where: 'is_active=1 AND type=?', whereArgs: [type], orderBy: 'name');
  }

  Future<String> addCategory({required String name, required String type, String icon = 'category'}) async {
    final db = await database;
    final id = _id();
    await db.insert('categories', {
      'id': id,
      'name': name.trim(),
      'type': type,
      'icon': icon,
      'color': type == 'income' ? '#159A76' : '#D85C65',
      'is_default': 0,
      'is_active': 1,
    });
    return id;
  }

  Future<List>> getTransactions({String? type, String? walletId, int? limit}) async {
    final db = await database;
    final where = <String>[];
    final args = <Object?>[];
    if (type != null && type != 'all') {
      where.add('t.type=?');
      args.add(type);
    }
    if (walletId != null) {
      where.add('(t.wallet_id=? OR t.source_wallet_id=? OR t.destination_wallet_id=?)');
      args.addAll([walletId, walletId, walletId]);
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final limitSql = limit == null ? '' : 'LIMIT $limit';
    return db.rawQuery('''
      SELECT t.*, c.name AS category_name, c.icon AS category_icon,
        w.name AS wallet_name, sw.name AS source_wallet_name, dw.name AS destination_wallet_name
      FROM transactions t
      LEFT JOIN categories c ON c.id=t.category_id
      LEFT JOIN wallets w ON w.id=t.wallet_id
      LEFT JOIN wallets sw ON sw.id=t.source_wallet_id
      LEFT JOIN wallets dw ON dw.id=t.destination_wallet_id
      $whereSql ORDER BY t.transaction_date DESC, t.created_at DESC $limitSql
    ''', args);
  }

  Future<List>> getTransactionsInRange({required DateTime start, required DateTime end}) async {
    final db = await database;
    final startIso = DateTime(start.year, start.month, start.day).toIso8601String();
    final endExclusiveIso = DateTime(end.year, end.month, end.day + 1).toIso8601String();
    return db.rawQuery('''
      SELECT t.*, c.name AS category_name, c.icon AS category_icon,
        w.name AS wallet_name, sw.name AS source_wallet_name, dw.name AS destination_wallet_name
      FROM transactions t
      LEFT JOIN categories c ON c.id=t.category_id
      LEFT JOIN wallets w ON w.id=t.wallet_id
      LEFT JOIN wallets sw ON sw.id=t.source_wallet_id
      LEFT JOIN wallets dw ON dw.id=t.destination_wallet_id
      WHERE t.transaction_date>=? AND t.transaction_date<?
      ORDER BY t.transaction_date DESC, t.created_at DESC
    ''', [startIso, endExclusiveIso]);
  }

  Future?> getTransaction(String id) async {
    final rows = await getTransactions();
    for (final row in rows) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  Future<int> addMoneyTransaction({
    required String type,
    required int amount,
    required String walletId,
    required String categoryId,
    required DateTime date,
    String? note,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final walletRows = await txn.query('wallets', where: 'id=? AND is_active=1', whereArgs: [walletId], limit: 1);
      if (walletRows.isEmpty) throw Exception('Wallet tidak ditemukan.');
      if (type == 'expense' && (walletRows.first['allow_negative'] as int? ?? 0) == 0) {
        final current = await _walletBalance(txn, walletId);
        if (current < amount) throw Exception('Saldo wallet tidak mencukupi.');
      }
      return txn.insert('transactions', {
        'id': _id(), 'type': type, 'amount': amount,
        'category_id': categoryId, 'wallet_id': walletId,
        'source_wallet_id': null, 'destination_wallet_id': null,
        'transaction_date': date.toIso8601String(), 'note': note?.trim(),
        'created_at': _now(), 'updated_at': _now(),
      });
    });
  }

  Future<void> addTransfer({
    required int amount,
    required String sourceWalletId,
    required String destinationWalletId,
    required DateTime date,
    String? note,
  }) async {
    if (sourceWalletId == destinationWalletId) throw Exception('Wallet asal dan tujuan tidak boleh sama.');
    final db = await database;
    await db.transaction((txn) async {
      final source = await txn.query('wallets', where: 'id=? AND is_active=1', whereArgs: [sourceWalletId], limit: 1);
      final destination = await txn.query('wallets', where: 'id=? AND is_active=1', whereArgs: [destinationWalletId], limit: 1);
      if (source.isEmpty || destination.isEmpty) throw Exception('Wallet tidak ditemukan.');
      final current = await _walletBalance(txn, sourceWalletId);
      if ((source.first['allow_negative'] as int? ?? 0) == 0 && current < amount) {
        throw Exception('Saldo wallet asal tidak mencukupi.');
      }
      await txn.insert('transactions', {
        'id': _id(), 'type': 'transfer', 'amount': amount,
        'category_id': null, 'wallet_id': null,
        'source_wallet_id': sourceWalletId, 'destination_wallet_id': destinationWalletId,
        'transaction_date': date.toIso8601String(), 'note': note?.trim(),
        'created_at': _now(), 'updated_at': _now(),
      });
    });
  }

  Future<int> _walletBalance(Transaction txn, String walletId) async {
    final rows = await txn.rawQuery('''
      SELECT w.opening_balance
        + COALESCE((SELECT SUM(amount) FROM transactions WHERE type='income' AND wallet_id=w.id),0)
        - COALESCE((SELECT SUM(amount) FROM transactions WHERE type='expense' AND wallet_id=w.id),0)
        + COALESCE((SELECT SUM(amount) FROM transactions WHERE type='transfer' AND destination_wallet_id=w.id),0)
        - COALESCE((SELECT SUM(amount) FROM transactions WHERE type='transfer' AND source_wallet_id=w.id),0) AS balance
      FROM wallets w WHERE w.id=?
    ''', [walletId]);
    return (rows.first['balance'] as num?)?.toInt() ?? 0;
  }

  Future<void> updateMoneyTransaction({
    required String id,
    required String type,
    required int amount,
    required String walletId,
    required String categoryId,
    required DateTime date,
    String? note,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final oldRows = await txn.query('transactions', where: 'id=? AND type IN (?,?)', whereArgs: [id, 'income', 'expense'], limit: 1);
      if (oldRows.isEmpty) throw Exception('Transaksi tidak ditemukan.');
      final walletRows = await txn.query('wallets', where: 'id=? AND is_active=1', whereArgs: [walletId], limit: 1);
      if (walletRows.isEmpty) throw Exception('Wallet tidak ditemukan.');
      if (type == 'expense' && (walletRows.first['allow_negative'] as int? ?? 0) == 0) {
        var available = await _walletBalance(txn, walletId);
        final old = oldRows.first;
        if (old['wallet_id'] == walletId) {
          final oldAmount = (old['amount'] as num).toInt();
          if (old['type'] == 'expense') available += oldAmount;
          if (old['type'] == 'income') available -= oldAmount;
        }
        if (available < amount) throw Exception('Saldo wallet tidak mencukupi.');
      }
      await txn.update('transactions', {
        'type': type, 'amount': amount, 'wallet_id': walletId,
        'category_id': categoryId, 'transaction_date': date.toIso8601String(),
        'note': note?.trim(), 'updated_at': _now(),
      }, where: 'id=?', whereArgs: [id]);
    });
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.delete('transactions', where: 'id=?', whereArgs: [id]);
  }

  Future> getMonthSummary({DateTime? date}) async {
    final now = date ?? DateTime.now();
    return getRangeSummary(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month + 1, 0),
    );
  }

  Future> getRangeSummary({required DateTime start, required DateTime end}) async {
    final db = await database;
    final startIso = DateTime(start.year, start.month, start.day).toIso8601String();
    final endExclusiveIso = DateTime(end.year, end.month, end.day + 1).toIso8601String();
    final rows = await db.rawQuery('''
      SELECT type, COALESCE(SUM(amount),0) AS total FROM transactions
      WHERE transaction_date>=? AND transaction_date<? AND type IN ('income','expense') GROUP BY type
    ''', [startIso, endExclusiveIso]);
    var income = 0;
    var expense = 0;
    for (final row in rows) {
      if (row['type'] == 'income') income = (row['total'] as num).toInt();
      if (row['type'] == 'expense') expense = (row['total'] as num).toInt();
    }
    return {'income': income, 'expense': expense, 'net': income - expense};
  }

  Future<List>> getExpenseByCategory({DateTime? date}) async {
    final now = date ?? DateTime.now();
    return getExpenseByCategoryRange(
      start: DateTime(now.year, now.month, 1),
      end: DateTime(now.year, now.month + 1, 0),
    );
  }

  Future<List>> getExpenseByCategoryRange({required DateTime start, required DateTime end}) async {
    final db = await database;
    final startIso = DateTime(start.year, start.month, start.day).toIso8601String();
    final endExclusiveIso = DateTime(end.year, end.month, end.day + 1).toIso8601String();
    return db.rawQuery('''
      SELECT c.id, c.name, c.icon, COALESCE(SUM(t.amount),0) AS total
      FROM categories c LEFT JOIN transactions t ON t.category_id=c.id AND t.type='expense'
        AND t.transaction_date>=? AND t.transaction_date<?
      WHERE c.type='expense' AND c.is_active=1
      GROUP BY c.id ORDER BY total DESC
    ''', [startIso, endExclusiveIso]);
  }

  Future<int> addBudget({required String categoryId, required int amount, required String month}) async {
    final db = await database;
    return db.insert('budgets', {
      'id': _id(), 'category_id': categoryId, 'amount': amount, 'month': month, 'created_at': _now(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List>> getBudgets({String? month}) async {
    final db = await database;
    final targetMonth = month ?? '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
    return db.rawQuery('''
      SELECT b.*, c.name AS category_name, c.icon AS category_icon,
        COALESCE((SELECT SUM(t.amount) FROM transactions t WHERE t.type='expense'
          AND t.category_id=b.category_id AND substr(t.transaction_date,1,7)=b.month),0) AS spent
      FROM budgets b LEFT JOIN categories c ON c.id=b.category_id
      WHERE b.month=? ORDER BY c.name
    ''', [targetMonth]);
  }

  Future<List>> getBudgetsForRange({
    required String periodKey,
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await database;
    final startIso = DateTime(start.year, start.month, start.day).toIso8601String();
    final endExclusiveIso = DateTime(end.year, end.month, end.day + 1).toIso8601String();
    return db.rawQuery('''
      SELECT b.*, c.name AS category_name, c.icon AS category_icon,
        COALESCE((SELECT SUM(t.amount) FROM transactions t WHERE t.type='expense'
          AND t.category_id=b.category_id
          AND t.transaction_date>=? AND t.transaction_date<?),0) AS spent
      FROM budgets b LEFT JOIN categories c ON c.id=b.category_id
      WHERE b.month=? ORDER BY c.name
    ''', [startIso, endExclusiveIso, periodKey]);
  }

  Future<void> copyBudgetsIfEmpty({required String fromPeriodKey, required String toPeriodKey}) async {
    if (fromPeriodKey == toPeriodKey) return;
    final db = await database;
    final existing = await db.query('budgets', where: 'month=?', whereArgs: [toPeriodKey], limit: 1);
    if (existing.isNotEmpty) return;
    final previous = await db.query('budgets', where: 'month=?', whereArgs: [fromPeriodKey]);
    if (previous.isEmpty) return;
    var seq = 0;
    for (final row in previous) {
      seq++;
      await db.insert('budgets', {
        'id': '${DateTime.now().microsecondsSinceEpoch}_$seq',
        'category_id': row['category_id'],
        'amount': row['amount'],
        'month': toPeriodKey,
        'created_at': _now(),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> deleteBudget(String id) async {
    final db = await database;
    await db.delete('budgets', where: 'id=?', whereArgs: [id]);
  }

  Future<int> addGoal({required String name, required int target, required int saved, DateTime? deadline}) async {
    final db = await database;
    return db.insert('savings_goals', {
      'id': _id(), 'name': name.trim(), 'target_amount': target, 'saved_amount': saved,
      'deadline': deadline?.toIso8601String(), 'created_at': _now(),
    });
  }

  Future<List>> getGoals() async {
    final db = await database;
    return db.query('savings_goals', orderBy: 'created_at DESC');
  }

  Future<void> updateGoalProgress(String id, int savedAmount) async {
    final db = await database;
    await db.update('savings_goals', {'saved_amount': savedAmount}, where: 'id=?', whereArgs: [id]);
  }

  Future<void> deleteGoal(String id) async {
    final db = await database;
    await db.delete('savings_goals', where: 'id=?', whereArgs: [id]);
  }

  Future<String> addSurplusToSavingsGoal({required int surplusAmount, String? preferredGoalId}) async {
    final db = await database;
    Map<String, Object?>? targetGoal;

    if (preferredGoalId != null && preferredGoalId.isNotEmpty) {
      final rows = await db.query('savings_goals', where: 'id=?', whereArgs: [preferredGoalId], limit: 1);
      if (rows.isNotEmpty) targetGoal = rows.first;
    }

    if (targetGoal == null) {
      final autoRows = await db.query(
        'savings_goals',
        where: 'name=?',
        whereArgs: ['Tabungan Sisa Anggaran'],
        limit: 1,
      );
      if (autoRows.isNotEmpty) targetGoal = autoRows.first;
    }

    if (targetGoal != null) {
      final currentSaved = (targetGoal['saved_amount'] as num?)?.toInt() ?? 0;
      final currentTarget = (targetGoal['target_amount'] as num?)?.toInt() ?? 0;
      final nextSaved = currentSaved + surplusAmount;
      final nextTarget = nextSaved > currentTarget ? nextSaved : currentTarget;
      await db.update(
        'savings_goals',
        {'saved_amount': nextSaved, 'target_amount': nextTarget},
        where: 'id=?',
        whereArgs: [targetGoal['id']],
      );
      return targetGoal['name'] as String? ?? 'Tabungan Sisa Anggaran';
    }

    const defaultName = 'Tabungan Sisa Anggaran';
    await db.insert('savings_goals', {
      'id': _id(),
      'name': defaultName,
      'target_amount': surplusAmount > 1000000 ? surplusAmount : 1000000,
      'saved_amount': surplusAmount,
      'deadline': null,
      'created_at': _now(),
    });
    return defaultName;
  }

  Future<void> addPeriodEvaluation({
    required String periodKey,
    required String periodLabel,
    required int totalLimit,
    required int totalSpent,
    required int diffAmount,
    required int savedToGoal,
    String? goalName,
    String? overCategories,
    required String evaluationNote,
  }) async {
    final db = await database;
    await _createEvaluationsTable(db);
    await db.insert('period_evaluations', {
      'id': _id(),
      'period_key': periodKey,
      'period_label': periodLabel,
      'total_limit': totalLimit,
      'total_spent': totalSpent,
      'diff_amount': diffAmount,
      'saved_to_goal': savedToGoal,
      'goal_name': goalName,
      'over_categories': overCategories,
      'evaluation_note': evaluationNote,
      'created_at': _now(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List>> getPeriodEvaluations() async {
    final db = await database;
    await _createEvaluationsTable(db);
    return db.query('period_evaluations', orderBy: 'created_at DESC');
  }

  Future<void> deletePeriodEvaluation(String id) async {
    final db = await database;
    await db.delete('period_evaluations', where: 'id=?', whereArgs: [id]);
  }

  Future> exportBackup() async {
    final db = await database;
    final wallets = await db.query('wallets');
    final categories = await db.query('categories');
    final transactions = await db.query('transactions');
    final budgets = await db.query('budgets');
    final goals = await db.query('savings_goals');
    return {
      'app': 'KyyWallet', 'version': 1, 'created_at': _now(),
      'wallets': wallets, 'categories': categories, 'transactions': transactions,
      'budgets': budgets, 'savings_goals': goals,
    };
  }

  Future<void> restoreBackup(String jsonText) async {
    final decoded = jsonDecode(jsonText);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'KyyWallet' || decoded['version'] != 1) {
      throw Exception('File backup tidak valid atau bukan backup KyyWallet.');
    }
    final db = await database;
    await db.transaction((txn) async {
      for (final table in ['transactions', 'budgets', 'savings_goals', 'wallets', 'categories']) {
        await txn.delete(table);
      }
      Future<void> insertRows(String table, String key) async {
        final rows = decoded[key];
        if (rows is! List) return;
        for (final item in rows) {
          if (item is Map) {
            await txn.insert(table, Map<String, Object?>.from(item), conflictAlgorithm: ConflictAlgorithm.replace);
          }
        }
      }
      await insertRows('wallets', 'wallets');
      await insertRows('categories', 'categories');
      await insertRows('transactions', 'transactions');
      await insertRows('budgets', 'budgets');
      await insertRows('savings_goals', 'savings_goals');
      if ((await txn.query('categories')).isEmpty) await _seedCategories(txn);
    });
  }
}
