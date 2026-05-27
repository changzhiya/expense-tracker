import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../data/transaction_repository.dart';

/// Singleton database instance.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() async {
    // Drift's NativeDatabase will be closed automatically, but explicit
    // disposal is good practice if we expose a close() in the future.
  });
  return db;
});

/// Repository wired to the database provider.
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return TransactionRepository(db);
});
