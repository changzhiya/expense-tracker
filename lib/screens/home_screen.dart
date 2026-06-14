import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../core/constants/categories.dart';
import '../core/database/app_database.dart';
import '../features/transactions/providers/transaction_providers.dart';
import '../features/statistics/providers/statistics_providers.dart';
import '../features/import/providers/import_providers.dart';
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
  List<TransactionData> _transactions = [];
  bool _isLoading = true;

  // 多选模式
  bool _isMultiSelectMode = false;
  final Set<int> _selectedIds = {};

  // 动画列表 key
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _loadTransactions();
  }

  Future<void> _refreshData() async {
    _refreshStats();
    await _loadTransactions();
  }

  Future<void> _loadTransactions() async {
    setState(() => _isLoading = true);
    final repository = ref.read(transactionRepositoryProvider);
    final selectedDate = _selectedDate;

    List<TransactionData> transactions;
    switch (_selectedPeriod) {
      case 0: // 今天
        final start = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
        final end = DateTime(selectedDate.year, selectedDate.month, selectedDate.day, 23, 59, 59);
        transactions = await repository.getTransactions(startTime: start, endTime: end);
        break;
      case 1: // 本周
        final weekStart = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
        final normalizedWeekStart = DateTime(weekStart.year, weekStart.month, weekStart.day);
        final weekEnd = normalizedWeekStart.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
        transactions = await repository.getTransactions(startTime: normalizedWeekStart, endTime: weekEnd);
        break;
      case 2: // 本月
        final start = DateTime(selectedDate.year, selectedDate.month, 1);
        final end = DateTime(selectedDate.year, selectedDate.month + 1, 0, 23, 59, 59);
        transactions = await repository.getTransactions(startTime: start, endTime: end);
        break;
      default:
        transactions = [];
    }

    if (mounted) {
      setState(() {
        _transactions = transactions;
        _isLoading = false;
      });
    }
  }

  void _toggleMultiSelectMode() {
    setState(() {
      _isMultiSelectMode = !_isMultiSelectMode;
      if (!_isMultiSelectMode) {
        _selectedIds.clear();
      }
    });
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _selectAll() {
    setState(() {
      if (_selectedIds.length == _transactions.length) {
        _selectedIds.clear();
      } else {
        _selectedIds.clear();
        _selectedIds.addAll(_transactions.map((t) => t.id));
      }
    });
  }

  // 骨架屏加载占位
  Widget _buildSkeletonList() {
    return ListView.builder(
      itemCount: 5,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // 图标占位
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 16,
                      width: 120,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 12,
                      width: 80,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 16,
                width: 60,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 带动画的删除单条记录
  void _deleteWithAnimation(int index, TransactionData item) {
    _listKey.currentState?.removeItem(
      index,
      (context, animation) => SizeTransition(
        sizeFactor: animation,
        child: FadeTransition(
          opacity: animation,
          child: _buildTransactionItemFromData(item),
        ),
      ),
      duration: const Duration(milliseconds: 300),
    );
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) return;

    final count = _selectedIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('批量删除'),
        content: Text('确定要删除选中的 $count 条记录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // 先保存要删除的 ID 列表
    final idsToDelete = Set<int>.from(_selectedIds);
    _selectedIds.clear();
    _isMultiSelectMode = false;

    // 从后往前删除，保持索引有效
    final itemsToRemove = _transactions
        .asMap()
        .entries
        .where((e) => idsToDelete.contains(e.value.id))
        .toList()
        .reversed;

    for (final entry in itemsToRemove) {
      final item = entry.value;
      _transactions.removeAt(entry.key);
      _deleteWithAnimation(entry.key, item);
    }

    // 从数据库删除
    final repository = ref.read(transactionRepositoryProvider);
    for (final id in idsToDelete) {
      await repository.deleteTransaction(id);
    }

    // 刷新统计数据
    _refreshStats();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已删除 $count 条记录')),
      );
    }
  }

  void _refreshStats() {
    // 刷新首页统计数据
    ref.invalidate(todayStatsProvider);
    ref.invalidate(monthlyStatsProvider);
    ref.invalidate(weekStatsProvider2);

    // 刷新统计页面数据
    ref.invalidate(weekStatsProvider);
    ref.invalidate(monthStatsProvider);
    ref.invalidate(yearStatsProvider);
    ref.invalidate(yearlyStatsProvider);
    ref.invalidate(monthlyStatsByDateProvider);
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(_currentStatsProvider);

    // 监听导入状态，导入完成后刷新数据
    ref.listen<ImportState>(importProvider, (prev, next) {
      if (next.stage == ImportStage.done && prev?.stage != ImportStage.done) {
        _loadTransactions();
        _refreshStats();
      }
    });

    // 监听交易 provider 变化，当添加新交易后自动刷新列表
    final currentTransactionsProvider = _currentTransactionsProvider;
    final transactionsAsync = ref.watch(currentTransactionsProvider);

    // 当 provider 数据更新时，同步更新本地列表
    transactionsAsync.whenData((transactions) {
      if (mounted && !_isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _transactions != transactions) {
            setState(() {
              _transactions = transactions;
            });
          }
        });
      }
    });

    return SafeArea(
      child: Column(
        children: [
          // 顶部栏
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _isMultiSelectMode
                    ? TextButton(
                        onPressed: _toggleMultiSelectMode,
                        child: const Text('取消', style: TextStyle(color: AppColors.primary)),
                      )
                    : Semantics(
                        label: '刷新页面',
                        button: true,
                        child: GestureDetector(
                          onTap: _refreshData,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.primary, width: 2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.refresh, size: 14, color: AppColors.primary),
                          ),
                        ),
                      ),
                _isMultiSelectMode
                    ? Text(
                        '已选 ${_selectedIds.length} 项',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      )
                    : Row(
                        children: [
                          Semantics(
                            label: '批量选择',
                            button: true,
                            child: GestureDetector(
                              onTap: _toggleMultiSelectMode,
                              child: const Icon(Icons.checklist, color: AppColors.primary, size: 24),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Semantics(
                            label: '日历',
                            child: const Icon(Icons.calendar_today, color: AppColors.primary, size: 22),
                          ),
                        ],
                      ),
              ],
            ),
          ),

          // 月份选择器 + 收支汇总（手账风格）
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 左侧：年月选择器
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
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, color: AppColors.textPrimary, size: 20),
                        ],
                      ),
                    ],
                  ),
                ),
                // 右侧：收支汇总
                statsAsync.when(
                  data: (stats) => Row(
                    children: [
                      _buildSummaryItem('收入', stats.income.toStringAsFixed(2)),
                      const SizedBox(width: 40),
                      _buildSummaryItem('支出', stats.expense.toStringAsFixed(2)),
                    ],
                  ),
                  loading: () => Row(
                    children: [
                      _buildSummaryItem('收入', '0.00'),
                      const SizedBox(width: 40),
                      _buildSummaryItem('支出', '0.00'),
                    ],
                  ),
                  error: (_, __) => Row(
                    children: [
                      _buildSummaryItem('收入', '0.00'),
                      const SizedBox(width: 40),
                      _buildSummaryItem('支出', '0.00'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 快捷入口（手账本风格装饰框）
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFFBF7F0), // 米白色手账背景
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFE8DFD0), // 浅棕色边框
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // 账单卡片
                  _buildNotebookCard(
                    icon: Icons.receipt_long,
                    title: '账单',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const BillsScreen()),
                      );
                    },
                  ),
                  // 分隔线
                  Container(
                    width: 1,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFFE0D6C8).withOpacity(0.2),
                          const Color(0xFFE0D6C8),
                          const Color(0xFFE0D6C8).withOpacity(0.2),
                        ],
                      ),
                    ),
                  ),
                  // 预算卡片
                  _buildNotebookCard(
                    icon: Icons.savings,
                    title: '预算',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const BudgetScreen()),
                      );
                    },
                  ),
                ],
              ),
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
                Row(
                  children: [
                    Text(
                      '支出: ${_transactions.where((t) => t.type == 'expense').fold<double>(0, (sum, t) => sum + t.amount).toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      label: '刷新列表',
                      button: true,
                      child: GestureDetector(
                        onTap: _loadTransactions,
                        child: const Icon(Icons.refresh, size: 18, color: AppColors.textMuted),
                      ),
                    ),
                  ],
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
              child: RefreshIndicator(
                onRefresh: _refreshData,
                child: _isLoading
                    ? _buildSkeletonList()
                    : _transactions.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: MediaQuery.of(context).size.height * 0.3,
                                child: const Center(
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
                                ),
                              ),
                            ],
                          )
                        : AnimatedList(
                            key: _listKey,
                            initialItemCount: _transactions.length,
                            padding: EdgeInsets.zero,
                            itemBuilder: (context, index, animation) {
                              if (index >= _transactions.length) return const SizedBox.shrink();
                              final t = _transactions[index];
                              final isLast = index == _transactions.length - 1;
                              return SizeTransition(
                                sizeFactor: animation,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _isMultiSelectMode
                                        ? _buildMultiSelectItem(t)
                                        : _buildDismissibleItem(t),
                                    if (!isLast)
                                      Container(
                                        height: 1,
                                        color: AppColors.dividerLight,
                                        margin: EdgeInsets.only(left: _isMultiSelectMode ? 16 : 68),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ),
          ),

          // 底部操作栏（多选模式）
          if (_isMultiSelectMode)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    // 全选按钮
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectAll,
                        icon: Icon(
                          _selectedIds.length == _transactions.length && _transactions.isNotEmpty
                              ? Icons.check_box
                              : Icons.check_box_outline_blank,
                          size: 20,
                        ),
                        label: Text(_selectedIds.length == _transactions.length && _transactions.isNotEmpty ? '取消全选' : '全选'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // 删除按钮
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _selectedIds.isEmpty ? null : _deleteSelected,
                        icon: const Icon(Icons.delete, size: 20),
                        label: Text('删除 (${_selectedIds.length})'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedIds.isEmpty ? Colors.grey : Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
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

  Widget _buildSummaryItem(String label, String amount) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          amount,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildNotebookCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodTab(String label, int index) {
    final isSelected = _selectedPeriod == index;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedPeriod = index);
        _loadTransactions();
      },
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

  Widget _buildMultiSelectItem(TransactionData t) {
    final allCategories = [...defaultExpenseCategories, ...defaultIncomeCategories];
    final config = allCategories.firstWhere(
      (c) => c.name == t.category,
      orElse: () => CategoryConfig.fallback(t.category),
    );

    final isExpense = t.type == 'expense';
    final amountStr = isExpense ? '-${t.amount.toStringAsFixed(2)}' : '+${t.amount.toStringAsFixed(2)}';
    final isSelected = _selectedIds.contains(t.id);

    // 格式化时间
    final timeStr = _selectedPeriod == 0
        ? '${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}'
        : '${t.time.month}月${t.time.day}日 ${t.time.hour.toString().padLeft(2, '0')}:${t.time.minute.toString().padLeft(2, '0')}';

    return GestureDetector(
      onTap: () => _toggleSelection(t.id),
      child: Container(
        color: isSelected ? AppColors.primary.withOpacity(0.05) : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // 复选框
            Icon(
              isSelected ? Icons.check_box : Icons.check_box_outline_blank,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
              size: 24,
            ),
            const SizedBox(width: 12),
            // 图标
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
            // 内容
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
            // 金额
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
      ),
    );
  }

  Widget _buildDismissibleItem(TransactionData t) {
    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) => _showDeleteConfirmDialog(t),
      onDismissed: (direction) => _deleteTransaction(t.id),
      child: _buildTransactionItemFromData(t),
    );
  }

  Future<bool?> _showDeleteConfirmDialog(TransactionData t) {
    final isExpense = t.type == 'expense';
    final amountStr = isExpense ? '-${t.amount.toStringAsFixed(2)}' : '+${t.amount.toStringAsFixed(2)}';

    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除记录'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('确定要删除这条记录吗？'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${t.category} · ${t.time.month}/${t.time.day}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    amountStr,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isExpense ? AppColors.pink : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTransaction(int id) async {
    // 找到索引并播放动画
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final item = _transactions[index];

    // 从数据列表移除
    _transactions.removeAt(index);
    // 播放删除动画
    _deleteWithAnimation(index, item);

    final repository = ref.read(transactionRepositoryProvider);
    await repository.deleteTransaction(id);

    // 刷新统计数据
    _refreshStats();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已删除')),
      );
    }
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

  // 根据选择的时间范围获取交易列表 provider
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
                Navigator.of(context).pop();
                _loadTransactions();
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }
}
