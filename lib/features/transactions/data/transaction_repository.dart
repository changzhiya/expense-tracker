import '../../../core/database/app_database.dart';

/// Thin wrapper around [AppDatabase] for transaction operations.
///
/// All write operations in the app should go through this class so that
/// business logic stays decoupled from raw SQL.
class TransactionRepository {
  final AppDatabase _db;

  TransactionRepository(this._db);

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  /// Insert a single transaction.
  Future<int> insertTransaction({
    required DateTime time,
    required double amount,
    required String title,
    required String category,
    required String type,
    String source = 'manual',
  }) {
    return _db.insertTransaction(
      time: time,
      amount: amount,
      title: title,
      category: category,
      type: type,
      source: source,
    );
  }

  /// Bulk-insert transactions (e.g. CSV import).
  Future<void> insertTransactions(List<Map<String, dynamic>> rows) {
    return _db.insertTransactions(rows);
  }

  /// Delete a transaction by id.
  Future<int> deleteTransaction(int id) {
    return _db.deleteTransaction(id);
  }

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  /// Query transactions with optional filters.
  Future<List<TransactionData>> getTransactions({
    DateTime? startTime,
    DateTime? endTime,
    String? type,
  }) {
    return _db.getTransactions(
      startTime: startTime,
      endTime: endTime,
      type: type,
    );
  }

  /// Get a single transaction by id.
  Future<TransactionData?> getTransactionById(int id) {
    return _db.getTransactionById(id);
  }

  /// Monthly income/expense summary.
  Future<MonthlyStats> getMonthlyStats(DateTime month) {
    return _db.getMonthlyStats(month);
  }
}
