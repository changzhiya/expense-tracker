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

/// Selected date provider for filtering transactions.
final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

/// Provider for monthly transactions (based on selected date).
final monthlyTransactionsProvider = FutureProvider<List<TransactionData>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final start = DateTime(selectedDate.year, selectedDate.month, 1);
  final end = DateTime(selectedDate.year, selectedDate.month + 1, 0, 23, 59, 59);
  return repository.getTransactions(startTime: start, endTime: end);
});

/// Provider for today's transactions (based on selected date).
final todayTransactionsProvider = FutureProvider<List<TransactionData>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final start = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
  final end = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, 23, 59, 59);
  return repository.getTransactions(startTime: start, endTime: end);
});

/// Provider for monthly stats (based on selected date).
final monthlyStatsProvider = FutureProvider<MonthlyStats>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  return repository.getMonthlyStats(selectedDate);
});

/// Provider for today's stats (based on selected date).
final todayStatsProvider = FutureProvider<MonthlyStats>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final start = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
  final end = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, 23, 59, 59);
  final transactions = await repository.getTransactions(startTime: start, endTime: end);

  double income = 0;
  double expense = 0;
  for (final t in transactions) {
    if (t.type == 'income') {
      income += t.amount;
    } else {
      expense += t.amount;
    }
  }
  return MonthlyStats(income: income, expense: expense);
});

/// Provider for this week's stats (based on selected date).
final weekStatsProvider2 = FutureProvider<MonthlyStats>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final weekStart = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
  final normalizedWeekStart = DateTime(weekStart.year, weekStart.month, weekStart.day);
  final weekEnd = normalizedWeekStart.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

  final transactions = await repository.getTransactions(startTime: normalizedWeekStart, endTime: weekEnd);

  double income = 0;
  double expense = 0;
  for (final t in transactions) {
    if (t.type == 'income') {
      income += t.amount;
    } else {
      expense += t.amount;
    }
  }
  return MonthlyStats(income: income, expense: expense);
});

/// Provider for this week's transactions (based on selected date).
final weekTransactionsProvider = FutureProvider<List<TransactionData>>((ref) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final weekStart = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
  final normalizedWeekStart = DateTime(weekStart.year, weekStart.month, weekStart.day);
  final weekEnd = normalizedWeekStart.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

  return repository.getTransactions(startTime: normalizedWeekStart, endTime: weekEnd);
});
