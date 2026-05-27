import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../data/statistics_repository.dart';

final statisticsRepositoryProvider = Provider<StatisticsRepository>((ref) {
  return StatisticsRepository(ref.watch(databaseProvider));
});

final weekStatsProvider = FutureProvider<WeekStats>((ref) async {
  final repository = ref.watch(statisticsRepositoryProvider);

  // 获取本周一
  final now = DateTime.now();
  final weekStart = now.subtract(Duration(days: now.weekday - 1));
  final normalizedWeekStart = DateTime(weekStart.year, weekStart.month, weekStart.day);

  return repository.getWeekStats(normalizedWeekStart);
});

/// Provider for monthly stats (for bills screen).
final monthStatsProvider = FutureProvider.family<MonthStats, ({int year, int month})>((ref, params) async {
  final repository = ref.watch(statisticsRepositoryProvider);
  final date = DateTime(params.year, params.month, 1);
  return repository.getMonthStats(date);
});

/// Provider for year stats.
final yearStatsProvider = FutureProvider.family<YearStats, int>((ref, year) async {
  final repository = ref.watch(statisticsRepositoryProvider);
  return repository.getYearStats(year);
});

/// Provider for yearly stats (income/expense summary).
final yearlyStatsProvider = FutureProvider.family<MonthlyStats, int>((ref, year) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final start = DateTime(year, 1, 1);
  final end = DateTime(year, 12, 31, 23, 59, 59);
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

/// Provider for monthly stats by year and month.
final monthlyStatsByDateProvider = FutureProvider.family<MonthlyStats, ({int year, int month})>((ref, params) async {
  final repository = ref.watch(transactionRepositoryProvider);
  final start = DateTime(params.year, params.month, 1);
  final end = DateTime(params.year, params.month + 1, 0, 23, 59, 59);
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
