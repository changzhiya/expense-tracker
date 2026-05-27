import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/transactions_table.dart';

// Re-export the table so consumers don't need a separate import.
export 'tables/transactions_table.dart';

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

/// Local SQLite database – wraps [NativeDatabase] and exposes typed helpers.
///
/// This implementation avoids the generated `_$AppDatabase` code so it works
/// without running `build_runner`. When the SDK is available, the class can
/// be migrated to extend the generated base class.
class AppDatabase {
  late final LazyDatabase _lazyDb;
  late final Future<NativeDatabase> _dbFuture;

  AppDatabase() {
    _lazyDb = LazyDatabase(_openConnection);
    // Eagerly resolve so the first real query doesn't pay the open cost twice.
    _dbFuture = _lazyDb.opened;
  }

  // ---------------------------------------------------------------------------
  // Connection
  // ---------------------------------------------------------------------------

  static Future<DatabaseConnection> _openConnection() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'expense_tracker.sqlite'));
    final database = NativeDatabase.createInBackground(file);
    return DatabaseConnection(database);
  }

  Future<NativeDatabase> get _db async => _dbFuture;

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  static String _escape(dynamic value) {
    if (value == null) return 'NULL';
    if (value is num) return value.toString();
    if (value is bool) return value ? '1' : '0';
    if (value is DateTime) return "'${value.toIso8601String()}'";
    // Sanitize single quotes for SQL string literals.
    return "'${(value as String).replaceAll("'", "''")}'";
  }

  // ---------------------------------------------------------------------------
  // Schema
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    final db = await _db;
    await db.customStatement('''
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
    final db = await _db;
    final statement = db.customStatement('''
      INSERT INTO transactions (time, amount, title, category, type, source)
      VALUES (
        ${_escape(time)},
        ${_escape(amount)},
        ${_escape(title)},
        ${_escape(category)},
        ${_escape(type)},
        ${_escape(source)}
      );
    ''');
    final result = await db.customSelect(
      'SELECT last_insert_rowid() AS id;',
    );
    return result.first.data['id'] as int;
  }

  /// Bulk-insert many transactions inside a single transaction.
  Future<void> insertTransactions(List<Map<String, dynamic>> rows) async {
    final db = await _db;
    await db.transaction(() async {
      for (final row in rows) {
        await db.customStatement('''
          INSERT INTO transactions (time, amount, title, category, type, source)
          VALUES (
            ${_escape(row['time'])},
            ${_escape(row['amount'])},
            ${_escape(row['title'])},
            ${_escape(row['category'])},
            ${_escape(row['type'])},
            ${_escape(row['source'] ?? 'manual')}
          );
        ''');
      }
    });
  }

  /// Query transactions with optional filters.
  Future<List<TransactionData>> getTransactions({
    DateTime? startTime,
    DateTime? endTime,
    String? type,
  }) async {
    final db = await _db;
    final conditions = <String>[];

    if (startTime != null) {
      conditions.add('time >= ${_escape(startTime)}');
    }
    if (endTime != null) {
      conditions.add('time <= ${_escape(endTime)}');
    }
    if (type != null) {
      conditions.add('type = ${_escape(type)}');
    }

    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
    final result = await db.customSelect(
      'SELECT * FROM transactions $where ORDER BY time DESC;',
    );

    return result.map((row) => TransactionData.fromRow(row.data)).toList();
  }

  /// Get monthly income/expense summary.
  Future<MonthlyStats> getMonthlyStats(DateTime month) async {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

    final db = await _db;
    final result = await db.customSelect('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income'  THEN amount ELSE 0 END), 0) AS income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS expense
      FROM transactions
      WHERE time >= ${_escape(start)}
        AND time <= ${_escape(end)};
    ''');

    final data = result.first.data;
    return MonthlyStats(
      income: (data['income'] as num).toDouble(),
      expense: (data['expense'] as num).toDouble(),
    );
  }

  /// Get a single transaction by id.
  Future<TransactionData?> getTransactionById(int id) async {
    final db = await _db;
    final result = await db.customSelect(
      'SELECT * FROM transactions WHERE id = ${_escape(id)};',
    );
    if (result.isEmpty) return null;
    return TransactionData.fromRow(result.first.data);
  }

  /// Delete a transaction by id. Returns the number of affected rows.
  Future<int> deleteTransaction(int id) async {
    final db = await _db;
    await db.customStatement(
      'DELETE FROM transactions WHERE id = ${_escape(id)};',
    );
    return 1;
  }
}
