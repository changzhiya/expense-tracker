import 'dart:io';

import 'package:sqlite3/sqlite3.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Data class returned by transaction queries.
class TransactionData {
  final int id;
  final DateTime time;
  final double amount;
  final String title;
  final String category;
  final String type;
  final String source;
  final DateTime createdAt;

  TransactionData({
    required this.id,
    required this.time,
    required this.amount,
    required this.title,
    required this.category,
    required this.type,
    required this.source,
    required this.createdAt,
  });

  factory TransactionData.fromRow(Map<String, dynamic> row) {
    return TransactionData(
      id: row['id'] as int,
      time: DateTime.parse(row['time'] as String),
      amount: (row['amount'] as num).toDouble(),
      title: row['title'] as String,
      category: row['category'] as String,
      type: row['type'] as String,
      source: row['source'] as String,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}

/// Monthly income/expense summary.
class MonthlyStats {
  final double income;
  final double expense;

  const MonthlyStats({required this.income, required this.expense});
}

/// Data class returned by chat message queries.
class ChatMessageData {
  final int id;
  final String role;
  final String content;
  final bool isTracking;
  final DateTime createdAt;

  ChatMessageData({
    required this.id,
    required this.role,
    required this.content,
    required this.isTracking,
    required this.createdAt,
  });

  factory ChatMessageData.fromRow(Map<String, dynamic> row) {
    return ChatMessageData(
      id: row['id'] as int,
      role: row['role'] as String,
      content: row['content'] as String,
      isTracking: (row['is_tracking'] as int) == 1,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}

/// Local SQLite database using sqlite3 package.
class AppDatabase {
  Database? _database;
  bool _initialized = false;

  Future<Database> get db async {
    if (_database != null) return _database!;
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'expense_tracker.sqlite'));
    _database = sqlite3.open(file.path);
    _database!.execute('PRAGMA journal_mode=WAL;');
    if (!_initialized) {
      await initialize();
      _initialized = true;
    }
    return _database!;
  }

  /// 关闭数据库连接，释放资源。
  void close() {
    _database?.dispose();
    _database = null;
    _initialized = false;
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// 将 DateTime 转换为 SQLite 文本格式。
  static String _dateTimeToSql(DateTime dt) => dt.toIso8601String();

  // ---------------------------------------------------------------------------
  // Schema
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    final database = await db;
    database.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        time       TEXT    NOT NULL,
        amount     REAL    NOT NULL,
        title      TEXT    NOT NULL,
        category   TEXT    NOT NULL,
        type       TEXT    NOT NULL,
        source     TEXT    NOT NULL DEFAULT 'manual',
        created_at TEXT    NOT NULL DEFAULT (datetime('now'))
      );
    ''');

    // 新增：预算表
    database.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        year_month TEXT    NOT NULL UNIQUE,
        amount     REAL    NOT NULL,
        created_at TEXT    NOT NULL DEFAULT (datetime('now'))
      );
    ''');

    // 新增：聊天记录表
    database.execute('''
      CREATE TABLE IF NOT EXISTS chat_messages (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        role        TEXT    NOT NULL,
        content     TEXT    NOT NULL,
        is_tracking INTEGER NOT NULL DEFAULT 0,
        created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
      );
    ''');

    // 新增：自定义分类表
    database.execute('''
      CREATE TABLE IF NOT EXISTS custom_categories (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        name       TEXT    NOT NULL,
        type       TEXT    NOT NULL,
        icon_code  INTEGER NOT NULL,
        color      INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT    NOT NULL DEFAULT (datetime('now'))
      );
    ''');

    // 自动清理 30 天前的聊天记录
    database.execute("DELETE FROM chat_messages WHERE created_at < datetime('now', '-30 days');");
  }

  // ---------------------------------------------------------------------------
  // CRUD – Transactions
  // ---------------------------------------------------------------------------

  /// Insert a single transaction. Returns the new row id.
  Future<int> insertTransaction({
    required DateTime time,
    required double amount,
    required String title,
    required String category,
    required String type,
    String source = 'manual',
  }) async {
    final database = await db;
    final stmt = database.prepare(
      'INSERT INTO transactions (time, amount, title, category, type, source) VALUES (?, ?, ?, ?, ?, ?)',
    );
    stmt.execute([
      _dateTimeToSql(time),
      amount,
      title,
      category,
      type,
      source,
    ]);
    stmt.dispose();
    final result = database.select('SELECT last_insert_rowid() AS id;');
    return result.first['id'] as int;
  }

  /// Bulk-insert many transactions inside a single transaction.
  Future<void> insertTransactions(List<Map<String, dynamic>> rows) async {
    final database = await db;
    database.execute('BEGIN TRANSACTION;');
    final stmt = database.prepare(
      'INSERT INTO transactions (time, amount, title, category, type, source) VALUES (?, ?, ?, ?, ?, ?)',
    );
    try {
      for (final row in rows) {
        stmt.execute([
          row['time'] is DateTime ? _dateTimeToSql(row['time'] as DateTime) : row['time'].toString(),
          row['amount'],
          row['title'],
          row['category'],
          row['type'],
          row['source'] ?? 'manual',
        ]);
      }
      database.execute('COMMIT;');
    } catch (e) {
      database.execute('ROLLBACK;');
      rethrow;
    } finally {
      stmt.dispose();
    }
  }

  /// Query transactions with optional filters.
  Future<List<TransactionData>> getTransactions({
    DateTime? startTime,
    DateTime? endTime,
    String? type,
  }) async {
    final database = await db;
    final conditions = <String>[];
    final params = <dynamic>[];

    if (startTime != null) {
      conditions.add('time >= ?');
      params.add(_dateTimeToSql(startTime));
    }
    if (endTime != null) {
      conditions.add('time <= ?');
      params.add(_dateTimeToSql(endTime));
    }
    if (type != null) {
      conditions.add('type = ?');
      params.add(type);
    }

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final sql = 'SELECT * FROM transactions $where ORDER BY time DESC';

    final stmt = database.prepare(sql);
    final result = stmt.select(params);
    stmt.dispose();

    return result.map((row) => TransactionData.fromRow(row)).toList();
  }

  /// Get monthly income/expense summary.
  Future<MonthlyStats> getMonthlyStats(DateTime month) async {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    final database = await db;
    final stmt = database.prepare('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income'  THEN amount ELSE 0 END), 0) AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS expense
      FROM transactions
      WHERE time >= ? AND time <= ?
    ''');
    final result = stmt.select([_dateTimeToSql(start), _dateTimeToSql(end)]);
    stmt.dispose();

    final data = result.first;
    return MonthlyStats(
      income: (data['income'] as num).toDouble(),
      expense: (data['expense'] as num).toDouble(),
    );
  }

  /// Get a single transaction by id.
  Future<TransactionData?> getTransactionById(int id) async {
    final database = await db;
    final stmt = database.prepare('SELECT * FROM transactions WHERE id = ?');
    final result = stmt.select([id]);
    stmt.dispose();
    if (result.isEmpty) return null;
    return TransactionData.fromRow(result.first);
  }

  /// Delete a transaction by id. Returns the number of affected rows.
  Future<int> deleteTransaction(int id) async {
    final database = await db;
    final stmt = database.prepare('DELETE FROM transactions WHERE id = ?');
    stmt.execute([id]);
    stmt.dispose();
    return 1;
  }

  // ---------------------------------------------------------------------------
  // CRUD – Budgets
  // ---------------------------------------------------------------------------

  /// 获取指定月份的预算金额。
  Future<double?> getBudget(String yearMonth) async {
    final database = await db;
    final stmt = database.prepare('SELECT amount FROM budgets WHERE year_month = ?');
    final result = stmt.select([yearMonth]);
    stmt.dispose();
    if (result.isEmpty) return null;
    return (result.first['amount'] as num).toDouble();
  }

  /// 插入或更新指定月份的预算（UPSERT）。
  Future<void> setBudget(String yearMonth, double amount) async {
    final database = await db;
    final stmt = database.prepare(
      'INSERT INTO budgets (year_month, amount) VALUES (?, ?) ON CONFLICT(year_month) DO UPDATE SET amount = ?',
    );
    stmt.execute([yearMonth, amount, amount]);
    stmt.dispose();
  }

  /// 获取所有月份的预算。
  Future<Map<String, double>> getAllBudgets() async {
    final database = await db;
    final result = database.select('SELECT year_month, amount FROM budgets ORDER BY year_month DESC;');
    return {for (final row in result) row['year_month'] as String: (row['amount'] as num).toDouble()};
  }

  // ---------------------------------------------------------------------------
  // CRUD – Chat Messages
  // ---------------------------------------------------------------------------

  /// 插入一条聊天消息。返回新行 id。
  Future<int> insertChatMessage({
    required String role,
    required String content,
    bool isTracking = false,
  }) async {
    final database = await db;
    final stmt = database.prepare(
      'INSERT INTO chat_messages (role, content, is_tracking) VALUES (?, ?, ?)',
    );
    stmt.execute([role, content, isTracking ? 1 : 0]);
    stmt.dispose();
    final result = database.select('SELECT last_insert_rowid() AS id;');
    return result.first['id'] as int;
  }

  /// 获取最近的聊天消息（按时间正序）。
  Future<List<ChatMessageData>> getChatMessages({int limit = 100}) async {
    final database = await db;
    final stmt = database.prepare('SELECT * FROM chat_messages ORDER BY created_at DESC LIMIT ?');
    final result = stmt.select([limit]);
    stmt.dispose();
    return result.reversed.map((row) => ChatMessageData.fromRow(row)).toList();
  }

  /// 清空所有聊天消息。
  Future<void> deleteAllChatMessages() async {
    final database = await db;
    database.execute('DELETE FROM chat_messages;');
  }

  // ---------------------------------------------------------------------------
  // CRUD – Custom Categories
  // ---------------------------------------------------------------------------

  /// 获取指定类型的自定义分类。
  Future<List<CustomCategoryData>> getCustomCategories(String type) async {
    final database = await db;
    final stmt = database.prepare('SELECT * FROM custom_categories WHERE type = ? ORDER BY sort_order ASC');
    final result = stmt.select([type]);
    stmt.dispose();
    return result.map((row) => CustomCategoryData.fromRow(row)).toList();
  }

  /// 插入自定义分类。返回新行 id。
  Future<int> insertCustomCategory({
    required String name,
    required String type,
    required int iconCode,
    required int color,
  }) async {
    final database = await db;
    final stmt = database.prepare(
      'INSERT INTO custom_categories (name, type, icon_code, color) VALUES (?, ?, ?, ?)',
    );
    stmt.execute([name, type, iconCode, color]);
    stmt.dispose();
    final result = database.select('SELECT last_insert_rowid() AS id;');
    return result.first['id'] as int;
  }

  /// 更新自定义分类名称。
  Future<void> updateCustomCategory(int id, String newName) async {
    final database = await db;
    final stmt = database.prepare('UPDATE custom_categories SET name = ? WHERE id = ?');
    stmt.execute([newName, id]);
    stmt.dispose();
  }

  /// 删除自定义分类。
  Future<void> deleteCustomCategory(int id) async {
    final database = await db;
    final stmt = database.prepare('DELETE FROM custom_categories WHERE id = ?');
    stmt.execute([id]);
    stmt.dispose();
  }
}

/// 自定义分类数据类。
class CustomCategoryData {
  final int id;
  final String name;
  final String type;
  final int iconCode;
  final int color;
  final int sortOrder;

  CustomCategoryData({
    required this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.color,
    required this.sortOrder,
  });

  factory CustomCategoryData.fromRow(Map<String, dynamic> row) {
    return CustomCategoryData(
      id: row['id'] as int,
      name: row['name'] as String,
      type: row['type'] as String,
      iconCode: row['icon_code'] as int,
      color: row['color'] as int,
      sortOrder: row['sort_order'] as int,
    );
  }
}
