import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/categories.dart';
import '../../features/statistics/providers/statistics_providers.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  String _selectedPeriod = '周';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // 标题
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '支出',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: AppColors.textPrimary),
              ],
            ),
          ),

          // 周/月/年 切换
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 16),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFEDE8E0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: ['周', '月', '年'].map((period) {
                  final isSelected = _selectedPeriod == period;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedPeriod = period),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          period,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppColors.textSecondary,
                            fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // 统计内容
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedPeriod) {
      case '周':
        return _buildWeekView();
      case '月':
        return _buildMonthView();
      case '年':
        return _buildYearView();
      default:
        return _buildWeekView();
    }
  }

  Widget _buildWeekView() {
    final weekStatsAsync = ref.watch(weekStatsProvider);

    return weekStatsAsync.when(
      data: (stats) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            _buildSummaryCard('本周', stats.totalExpense, stats.averageExpense),
            const SizedBox(height: 12),
            _buildChart(stats.dailyAmounts, 'day'),
            const SizedBox(height: 12),
            _buildRanking(stats.categoryAmounts, stats.totalExpense),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('加载失败: $e')),
    );
  }

  Widget _buildMonthView() {
    final now = DateTime.now();
    final monthStatsAsync = ref.watch(monthStatsProvider((year: now.year, month: now.month)));

    return monthStatsAsync.when(
      data: (stats) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            _buildSummaryCard('本月', stats.totalExpense, stats.averageExpense),
            const SizedBox(height: 12),
            _buildChart(stats.dailyAmounts, 'day'),
            const SizedBox(height: 12),
            _buildRanking(stats.categoryAmounts, stats.totalExpense),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('加载失败: $e')),
    );
  }

  Widget _buildYearView() {
    final now = DateTime.now();
    final yearStatsAsync = ref.watch(yearStatsProvider(now.year));

    return yearStatsAsync.when(
      data: (stats) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            _buildSummaryCard('本年', stats.totalExpense, stats.averageExpense),
            const SizedBox(height: 12),
            _buildChart(stats.monthlyAmounts, 'month'),
            const SizedBox(height: 12),
            _buildRanking(stats.categoryAmounts, stats.totalExpense),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('加载失败: $e')),
    );
  }

  Widget _buildSummaryCard(String title, double total, double average) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 10),
              _buildStatRow('总支出', total.toStringAsFixed(2)),
              const SizedBox(height: 6),
              _buildStatRow('平均值', average.toStringAsFixed(2)),
            ],
          ),
          Text(
            total.toStringAsFixed(0),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
        const SizedBox(width: 8),
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _buildChart(Map<String, double> data, String type) {
    final entries = data.entries.toList();
    final maxY = entries.map((e) => e.value).fold<double>(0, (max, v) => v > max ? v : max);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY > 0 ? maxY / 3 : 1,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: const Color(0xFFE0D8CE),
                    strokeWidth: 1,
                    dashArray: [5, 5],
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 35,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: _getInterval(entries.length),
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < entries.length) {
                          final label = type == 'month'
                              ? '${entries[index].key}月'
                              : entries[index].key;
                          return Text(
                            label,
                            style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: entries.asMap().entries.map((e) {
                      return FlSpot(e.key.toDouble(), e.value.value);
                    }).toList(),
                    isCurved: true,
                    color: AppColors.yellow,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: AppColors.yellow,
                          strokeWidth: 0,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _getInterval(int length) {
    if (length <= 7) return 1;
    if (length <= 14) return 2;
    if (length <= 31) return 5;
    return 1;
  }

  Widget _buildRanking(Map<String, double> categoryAmounts, double totalExpense) {
    final sortedCategories = categoryAmounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('支出排行榜', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const Icon(Icons.favorite_border, color: AppColors.pink, size: 20),
            ],
          ),
          const SizedBox(height: 16),
          if (sortedCategories.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('暂无数据', style: TextStyle(color: AppColors.textMuted)),
              ),
            )
          else
            ...sortedCategories.map((entry) {
              final percentage = totalExpense > 0
                  ? (entry.value / totalExpense * 100)
                  : 0.0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _getCategoryIcon(entry.key),
                    ),
                    const SizedBox(width: 10),
                    Text(entry.key, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary)),
                    const SizedBox(width: 8),
                    Text('${percentage.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    const Spacer(),
                    SizedBox(
                      width: 80,
                      child: LinearProgressIndicator(
                        value: percentage / 100,
                        backgroundColor: const Color(0xFFEDE8E0),
                        valueColor: AlwaysStoppedAnimation(
                          _getCategoryColor(entry.key),
                        ),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(entry.value.toStringAsFixed(0), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _getCategoryIcon(String category) {
    final allCategories = [...defaultExpenseCategories, ...defaultIncomeCategories];
    final config = allCategories.firstWhere(
      (c) => c.name == category,
      orElse: () => const CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
    );
    return Icon(config.icon, color: config.color, size: 18);
  }

  Color _getCategoryColor(String category) {
    final allCategories = [...defaultExpenseCategories, ...defaultIncomeCategories];
    final config = allCategories.firstWhere(
      (c) => c.name == category,
      orElse: () => const CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
    );
    return config.color;
  }
}
