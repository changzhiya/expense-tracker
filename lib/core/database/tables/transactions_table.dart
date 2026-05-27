/// Table definition for transactions.
///
/// This is kept for reference only. The actual table creation is done
/// in AppDatabase.initialize() using raw SQL.
class TransactionsTable {
  static const String tableName = 'transactions';
  static const String colId = 'id';
  static const String colTime = 'time';
  static const String colAmount = 'amount';
  static const String colTitle = 'title';
  static const String colCategory = 'category';
  static const String colType = 'type';
  static const String colSource = 'source';
  static const String colCreatedAt = 'created_at';
}
