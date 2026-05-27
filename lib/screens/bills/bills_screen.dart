import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../features/statistics/providers/statistics_providers.dart';
import '../../features/transactions/providers/transaction_providers.dart';

class BillsScreen extends ConsumerStatefulWidget {
  const BillsScreen({super.key});

  @override
  ConsumerState<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends ConsumerState<BillsScreen> {
  bool _isYearView = true;
  late int _selectedYear;
  late int _selectedMonth;

  @override
  void initState() {
    super.initState();
    _selectedYear = DateTime.now().year;
    _selectedMonth = DateTime.now().month;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: GestureDetector(
          onTap: _showYearMonthPicker,
          child: Row(
            children: [
              Text(
                _isYearView ? '$_selectedYear年' : '$_selectedYear年${_selectedMonth.toString().padLeft(2, '0')}月',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Icon(Icons.arrow_drop_down, color: AppColors.textPrimary),
            ],
          ),
        ),
        actions: [
          // 月账单/年账单切换
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE8E0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                _buildToggleButton('月账单', !_isYearView, () {
                  setState(() => _isYearView = false);
                }),
                _buildToggleButton('年账单', _isYearView, () {
                  setState(() => _isYearView = true);
                }),
              ],
            ),
          ),
        ],
      ),
      body: _isYearView ? _buildYearView() : _buildMonthView(),
    );
  }

  Widget _buildToggleButton(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildYearView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // 年度汇总卡片
          _buildYearSummaryCard(),
          const SizedBox(height: 20),
          // 月份列表
          _buildMonthlyList(),
        ],
      ),
    );
  }

  Widget _buildYearSummaryCard() {
    final yearlyStatsAsync = ref.watch(yearlyStatsProvider(_selectedYear));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: yearlyStatsAsync.when(
        data: (stats) {
          final balance = stats.income - stats.expense;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '年结余',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF4A3427),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                balance.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: balance >= 0 ? const Color(0xFF4A3427) : AppColors.pink,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    '年收入 ',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  Text(
                    stats.income.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  const SizedBox(width: 40),
                  const Text(
                    '年支出 ',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  Text(
                    stats.expense.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
    );
  }

  Widget _buildMonthlyList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 表头
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const SizedBox(width: 60, child: Text('月份', style: TextStyle(color: AppColors.textMuted, fontSize: 13))),
                Expanded(child: Center(child: Text('月收入', style: TextStyle(color: AppColors.textMuted, fontSize: 13)))),
                Expanded(child: Center(child: Text('月支出', style: TextStyle(color: AppColors.textMuted, fontSize: 13)))),
                Expanded(child: Center(child: Text('月结余', style: TextStyle(color: AppColors.textMuted, fontSize: 13)))),
                const SizedBox(width: 24),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.dividerLight),
          // 月份数据
          ...List.generate(12, (index) {
            final month = 12 - index;
            return _buildMonthRowWithStats(month);
          }),
        ],
      ),
    );
  }

  Widget _buildMonthRow(int month, double income, double expense) {
    final balance = income - expense;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.dividerLight, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              '$month月',
              style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                income.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 15,
                  color: income > 0 ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                expense.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 15,
                  color: expense > 0 ? AppColors.pink : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                balance.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: balance >= 0 ? AppColors.primary : AppColors.pink,
                ),
              ),
            ),
          ),
          const SizedBox(
            width: 24,
            child: Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthRowWithStats(int month) {
    final statsAsync = ref.watch(monthlyStatsByDateProvider((year: _selectedYear, month: month)));

    return statsAsync.when(
      data: (stats) => _buildMonthRow(month, stats.income, stats.expense),
      loading: () => _buildMonthRow(month, 0.00, 0.00),
      error: (_, __) => _buildMonthRow(month, 0.00, 0.00),
    );
  }

  Widget _buildMonthView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // 月度汇总卡片
          _buildMonthSummaryCard(),
          const SizedBox(height: 20),
          // 日列表
          _buildDailyList(),
        ],
      ),
    );
  }

  Widget _buildMonthSummaryCard() {
    final monthlyStatsAsync = ref.watch(monthlyStatsByDateProvider((year: _selectedYear, month: _selectedMonth)));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.yellow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: monthlyStatsAsync.when(
        data: (stats) {
          final balance = stats.income - stats.expense;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '月结余',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF4A3427),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                balance.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  color: balance >= 0 ? const Color(0xFF4A3427) : AppColors.pink,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    '月收入 ',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  Text(
                    stats.income.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  const SizedBox(width: 40),
                  const Text(
                    '月支出 ',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                  Text(
                    stats.expense.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A3427),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
    );
  }

  Widget _buildDailyList() {
    final daysInMonth = DateTime(_selectedYear, _selectedMonth + 1, 0).day;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // 表头
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const SizedBox(width: 60, child: Text('日期', style: TextStyle(color: AppColors.textMuted, fontSize: 13))),
                Expanded(child: Center(child: Text('日收入', style: TextStyle(color: AppColors.textMuted, fontSize: 13)))),
                Expanded(child: Center(child: Text('日支出', style: TextStyle(color: AppColors.textMuted, fontSize: 13)))),
                Expanded(child: Center(child: Text('日结余', style: TextStyle(color: AppColors.textMuted, fontSize: 13)))),
                const SizedBox(width: 24),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.dividerLight),
          // 日期数据
          ...List.generate(daysInMonth, (index) {
            final day = daysInMonth - index;
            return _buildDayRowWithStats(day);
          }),
        ],
      ),
    );
  }

  Widget _buildDayRow(int day, double income, double expense) {
    final balance = income - expense;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppColors.dividerLight, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              '$day日',
              style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                income.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 15,
                  color: income > 0 ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                expense.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 15,
                  color: expense > 0 ? AppColors.pink : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                balance.toStringAsFixed(2),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: balance >= 0 ? AppColors.primary : AppColors.pink,
                ),
              ),
            ),
          ),
          const SizedBox(
            width: 24,
            child: Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildDayRowWithStats(int day) {
    final start = DateTime(_selectedYear, _selectedMonth, day);
    final end = DateTime(_selectedYear, _selectedMonth, day, 23, 59, 59);

    return FutureBuilder<List<dynamic>>(
      future: ref.read(transactionRepositoryProvider).getTransactions(startTime: start, endTime: end),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildDayRow(day, 0.00, 0.00);
        }

        final transactions = snapshot.data ?? [];
        double income = 0;
        double expense = 0;
        for (final t in transactions) {
          if (t.type == 'income') {
            income += t.amount;
          } else {
            expense += t.amount;
          }
        }

        return _buildDayRow(day, income, expense);
      },
    );
  }

  void _showYearMonthPicker() {
    final currentYear = DateTime.now().year;
    final currentMonth = DateTime.now().month;
    int selectedYear = _selectedYear;
    int selectedMonth = _selectedMonth;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('选择年月'),
          content: SizedBox(
            width: 300,
            height: 300,
            child: Column(
              children: [
                // 年份选择
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        setDialogState(() => selectedYear--);
                      },
                    ),
                    Text(
                      '$selectedYear年',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () {
                        setDialogState(() => selectedYear++);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // 月份网格
                Expanded(
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      childAspectRatio: 1.5,
                    ),
                    itemCount: 12,
                    itemBuilder: (context, index) {
                      final month = index + 1;
                      final isSelected = month == selectedMonth;
                      final isCurrentMonth = month == currentMonth && selectedYear == currentYear;
                      return GestureDetector(
                        onTap: () {
                          setDialogState(() => selectedMonth = month);
                        },
                        child: Container(
                          margin: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : isCurrentMonth
                                    ? AppColors.primary.withOpacity(0.1)
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '$month月',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                color: isSelected
                                    ? Colors.white
                                    : isCurrentMonth
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _selectedYear = selectedYear;
                  _selectedMonth = selectedMonth;
                });
                Navigator.of(context).pop();
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }
}
