import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../core/constants/categories.dart';
import '../core/database/app_database.dart';
import '../features/transactions/providers/transaction_providers.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/add_transaction_sheet.dart';
import 'ai_chat/chat_screen.dart';
import 'statistics/statistics_screen.dart';
import 'settings/settings_screen.dart';
import 'bills/bills_screen.dart';
import 'budget/budget_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  final _screens = [
    const _HomeContent(),
    const SizedBox(), // 记账弹窗占位
    const ChatScreen(),
    const StatisticsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          if (index == 1) {
            _showAddTransactionSheet();
          } else {
            setState(() => _currentIndex = index);
          }
        },
      ),
    );
  }

  void _showAddTransactionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddTransactionSheet(),
    );
  }
}

class _HomeContent extends ConsumerStatefulWidget {
  const _HomeContent();

  @override
  ConsumerState<_HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends ConsumerState<_HomeContent> {
  int _selectedPeriod = 0; // 0: 今天, 1: 本周, 2: 本月
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(_currentTransactionsProvider);
    final statsAsync = ref.watch(_currentStatsProvider);

    return SafeArea(
      child: Column(
        children: [
          // 顶部栏
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.primary, width: 2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.menu, size: 14, color: AppColors.primary),
                ),
                const Icon(Icons.calendar_today, color: AppColors.primary, size: 22),
              ],
            ),
          ),

          // 月份选择器 + 收支汇总
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: _showMonthPicker,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_selectedDate.year}年',
                        style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                      ),
                      Row(
                        children: [
                          Text(
                            '${_selectedDate.month.toString().padLeft(2, '0')}月',
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, color: AppColors.textPrimary, size: 18),
                        ],
                      ),
                    ],
                  ),
                ),
                statsAsync.when(
                  data: (stats) => Row(
                    children: [
                      _buildSummaryItem('收入', stats.income.toStringAsFixed(2)),
                      const SizedBox(width: 24),
                      _buildSummaryItem('支出', stats.expense.toStringAsFixed(2)),
                    ],
                  ),
                  loading: () => Row(
                    children: [
                      _buildSummaryItem('收入', '0.00'),
                      const SizedBox(width: 24),
                      _buildSummaryItem('支出', '0.00'),
                    ],
                  ),
                  error: (_, __) => Row(
                    children: [
                      _buildSummaryItem('收入', '0.00'),
                      const SizedBox(width: 24),
                      _buildSummaryItem('支出', '0.00'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 快捷入口
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: _buildQuickCard(Icons.receipt_long, '账单', onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BillsScreen()),
                    );
                  }),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildQuickCard(Icons.savings, '预算', onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BudgetScreen()),
                    );
                  }),
                ),
              ],
            ),
          ),

          // 时间切换标签
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _buildPeriodTab('今天', 0),
                const SizedBox(width: 8),
                _buildPeriodTab('本周', 1),
                const SizedBox(width: 8),
                _buildPeriodTab('本月', 2),
              ],
            ),
          ),

          // 日期标题 + 支出
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _getDateRangeText(),
                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                transactionsAsync.when(
                  data: (transactions) {
                    final totalExpense = transactions
                        .where((t) => t.type == 'expense')
                        .fold<double>(0, (sum, t) => sum + t.amount);
                    return Text(
                      '支出: ${totalExpense.toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    );
                  },
                  loading: () => const Text('支出: 0', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  error: (_, __) => const Text('支出: 0', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                ),
              ],
            ),
          ),

          // 账单列表
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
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
              child: transactionsAsync.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long, size: 48, color: AppColors.textMuted),
                          SizedBox(height: 12),
                          Text(
                            '暂无记录',
                            style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '点击下方 + 开始记账',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: transactions.length,
                    separatorBuilder: (_, __) => Container(
                      height: 1,
                      color: AppColors.dividerLight,
                      margin: const EdgeInsets.only(left: 68),
                    ),
                    itemBuilder: (context, index) {
                      final t = transactions[index];
                      return _buildTransactionItemFromData(t);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('加载失败: $e')),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String amount) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(
          amount,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
      ],
    );
  }

  Widget _buildQuickCard(IconData icon, String title, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTab(String label, int index) {
    final isSelected = _selectedPeriod == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedPeriod = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : const Color(0xFFEDE8E0),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionItemFromData(TransactionData t) {
    final allCategories = [...defaultExpenseCategories, ...defaultIncomeCategories];
    final config = allCategories.firstWhere(
      (c) => c.name == t.category,
      orElse: () => CategoryConfig.fallback(t.category),
    );

    final isExpense = t.type == 'expense';
    final amountStr = isExpense ? '-${t.amount.toStringAsFixed(2)}' : '+${t.amount.toStringAsFixed(2)}';

    // 格式化时间（今天只显示时分，本周/本月显示日期+时分）
    final timeStr = _selectedPeriod == 0
        ? '${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}'
        : '${t.time.month}月${t.time.day}日 ${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(config.icon, color: config.color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '$timeStr · ${t.category}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Text(
            amountStr,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: isExpense ? AppColors.pink : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  String _getDateRangeText() {
    switch (_selectedPeriod) {
      case 0: // 今天
        return '${_selectedDate.month}月${_selectedDate.day}日 星期${_getWeekday(_selectedDate.weekday)}';
      case 1: // 本周
        final weekStart = _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
        final weekEnd = weekStart.add(const Duration(days: 6));
        return '${weekStart.month}/${weekStart.day} - ${weekEnd.month}/${weekEnd.day}';
      case 2: // 本月
        return '${_selectedDate.year}年${_selectedDate.month}月';
      default:
        return '';
    }
  }

  String _getWeekday(int weekday) {
    const days = ['一', '二', '三', '四', '五', '六', '日'];
    return days[weekday - 1];
  }

  // 根据选择的时间范围获取交易记录
  FutureProvider<List<TransactionData>> get _currentTransactionsProvider {
    switch (_selectedPeriod) {
      case 0: // 今天
        return todayTransactionsProvider;
      case 1: // 本周
        return weekTransactionsProvider;
      case 2: // 本月
        return monthlyTransactionsProvider;
      default:
        return todayTransactionsProvider;
    }
  }

  // 根据选择的时间范围获取统计数据
  FutureProvider<MonthlyStats> get _currentStatsProvider {
    switch (_selectedPeriod) {
      case 0: // 今天
        return todayStatsProvider;
      case 1: // 本周
        return weekStatsProvider2;
      case 2: // 本月
        return monthlyStatsProvider;
      default:
        return todayStatsProvider;
    }
  }

  void _showMonthPicker() {
    final currentYear = DateTime.now().year;
    final currentMonth = DateTime.now().month;
    int selectedYear = _selectedDate.year;
    int selectedMonth = _selectedDate.month;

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
                final newDate = DateTime(selectedYear, selectedMonth, 1);
                setState(() {
                  _selectedDate = newDate;
                });
                // 更新全局选中日期并刷新所有数据
                ref.read(selectedDateProvider.notifier).state = newDate;
                ref.invalidate(todayTransactionsProvider);
                ref.invalidate(todayStatsProvider);
                ref.invalidate(monthlyTransactionsProvider);
                ref.invalidate(monthlyStatsProvider);
                ref.invalidate(weekTransactionsProvider);
                ref.invalidate(weekStatsProvider2);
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
