import '../../../core/database/app_database.dart';

class StatisticsRepository {
  final AppDatabase _db;

  StatisticsRepository(this._db);

  // 获取周统计
  Future<WeekStats> getWeekStats(DateTime weekStart) async {
    final weekEnd = weekStart.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

    final transactions = await _db.getTransactions(
      startTime: weekStart,
      endTime: weekEnd,
      type: 'expense',
    );

    // 按天分组
    final dailyAmounts = <String, double>{};
    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      final key = '${day.day}';
      dailyAmounts[key] = 0;
    }

    for (final t in transactions) {
      final key = '${t.time.day}';
      dailyAmounts[key] = (dailyAmounts[key] ?? 0) + t.amount;
    }

    // 按分类统计
    final categoryAmounts = <String, double>{};
    for (final t in transactions) {
      categoryAmounts[t.category] = (categoryAmounts[t.category] ?? 0) + t.amount;
    }

    final totalExpense = transactions.fold<double>(0, (sum, t) => sum + t.amount);

    return WeekStats(
      dailyAmounts: dailyAmounts,
      categoryAmounts: categoryAmounts,
      totalExpense: totalExpense,
      averageExpense: totalExpense / 7,
    );
  }

  // 获取月统计
  Future<MonthStats> getMonthStats(DateTime month) async {
    final start = DateTime(month.year, month.month, 1);
    final end = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    final transactions = await _db.getTransactions(
      startTime: start,
      endTime: end,
      type: 'expense',
    );

    // 按天分组
    final dailyAmounts = <String, double>{};
    for (int i = 1; i <= daysInMonth; i++) {
      dailyAmounts['$i'] = 0;
    }

    for (final t in transactions) {
      final key = '${t.time.day}';
      dailyAmounts[key] = (dailyAmounts[key] ?? 0) + t.amount;
    }

    // 按分类统计
    final categoryAmounts = <String, double>{};
    for (final t in transactions) {
      categoryAmounts[t.category] = (categoryAmounts[t.category] ?? 0) + t.amount;
    }

    final totalExpense = transactions.fold<double>(0, (sum, t) => sum + t.amount);

    return MonthStats(
      dailyAmounts: dailyAmounts,
      categoryAmounts: categoryAmounts,
      totalExpense: totalExpense,
      averageExpense: totalExpense / daysInMonth,
    );
  }

  // 获取年统计
  Future<YearStats> getYearStats(int year) async {
    final start = DateTime(year, 1, 1);
    final end = DateTime(year, 12, 31, 23, 59, 59);

    final transactions = await _db.getTransactions(
      startTime: start,
      endTime: end,
      type: 'expense',
    );

    // 按月分组
    final monthlyAmounts = <String, double>{};
    for (int i = 1; i <= 12; i++) {
      monthlyAmounts['$i'] = 0;
    }

    for (final t in transactions) {
      final key = '${t.time.month}';
      monthlyAmounts[key] = (monthlyAmounts[key] ?? 0) + t.amount;
    }

    // 按分类统计
    final categoryAmounts = <String, double>{};
    for (final t in transactions) {
      categoryAmounts[t.category] = (categoryAmounts[t.category] ?? 0) + t.amount;
    }

    final totalExpense = transactions.fold<double>(0, (sum, t) => sum + t.amount);

    return YearStats(
      monthlyAmounts: monthlyAmounts,
      categoryAmounts: categoryAmounts,
      totalExpense: totalExpense,
      averageExpense: totalExpense / 12,
    );
  }
}

class WeekStats {
  final Map<String, double> dailyAmounts;
  final Map<String, double> categoryAmounts;
  final double totalExpense;
  final double averageExpense;

  WeekStats({
    required this.dailyAmounts,
    required this.categoryAmounts,
    required this.totalExpense,
    required this.averageExpense,
  });
}

class MonthStats {
  final Map<String, double> dailyAmounts;
  final Map<String, double> categoryAmounts;
  final double totalExpense;
  final double averageExpense;

  MonthStats({
    required this.dailyAmounts,
    required this.categoryAmounts,
    required this.totalExpense,
    required this.averageExpense,
  });
}

class YearStats {
  final Map<String, double> monthlyAmounts;
  final Map<String, double> categoryAmounts;
  final double totalExpense;
  final double averageExpense;

  YearStats({
    required this.monthlyAmounts,
    required this.categoryAmounts,
    required this.totalExpense,
    required this.averageExpense,
  });
}
