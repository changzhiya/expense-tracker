import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../features/transactions/providers/transaction_providers.dart';

/// 预算设置
class BudgetSettings {
  final double monthlyBudget;

  const BudgetSettings({this.monthlyBudget = 0.0});
}

/// 预算设置 Provider
final budgetProvider = StateProvider<BudgetSettings>((ref) {
  return const BudgetSettings(monthlyBudget: 0.0);
});

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  late TextEditingController _budgetController;

  @override
  void initState() {
    super.initState();
    _budgetController = TextEditingController();
    _loadBudget();
  }

  @override
  void dispose() {
    _budgetController.dispose();
    super.dispose();
  }

  void _loadBudget() {
    final budget = ref.read(budgetProvider);
    if (budget.monthlyBudget > 0) {
      _budgetController.text = budget.monthlyBudget.toStringAsFixed(0);
    }
  }

  void _saveBudget() {
    final amount = double.tryParse(_budgetController.text);
    if (amount != null && amount > 0) {
      ref.read(budgetProvider.notifier).state = BudgetSettings(monthlyBudget: amount);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('预算已保存')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthlyStatsAsync = ref.watch(monthlyStatsProvider);
    final budget = ref.watch(budgetProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.yellow,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF4A3427)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${DateTime.now().month.toString().padLeft(2, '0')}月预算',
              style: const TextStyle(
                color: Color(0xFF4A3427),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Color(0xFF4A3427)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _showEditBudgetDialog,
            child: const Text(
              '编辑',
              style: TextStyle(color: Color(0xFF4A3427)),
            ),
          ),
        ],
      ),
      body: monthlyStatsAsync.when(
        data: (stats) {
          final spent = stats.expense;
          final budgetAmount = budget.monthlyBudget;
          final remaining = budgetAmount - spent;
          final isOverBudget = remaining < 0 && budgetAmount > 0;
          final progress = budgetAmount > 0 ? (spent / budgetAmount).clamp(0.0, 1.0) : 0.0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // 预算卡片
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // 圆形进度条
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // 背景圆环
                            SizedBox(
                              width: 120,
                              height: 120,
                              child: CircularProgressIndicator(
                                value: 1.0,
                                strokeWidth: 12,
                                backgroundColor: const Color(0xFFEDE8E0),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.background,
                                ),
                              ),
                            ),
                            // 进度圆环
                            if (budgetAmount > 0)
                              SizedBox(
                                width: 120,
                                height: 120,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 12,
                                  backgroundColor: Colors.transparent,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isOverBudget ? AppColors.pink : AppColors.primary,
                                  ),
                                ),
                              ),
                            // 中心文字
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isOverBudget)
                                  const Text(
                                    '已超支',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.pink,
                                    ),
                                  )
                                else ...[
                                  const Text(
                                    '剩余',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  Text(
                                    remaining.toStringAsFixed(0),
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 24),
                      // 预算信息
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildInfoRow('剩余预算:', remaining.toStringAsFixed(2), isNegative: isOverBudget),
                            const Divider(color: AppColors.dividerLight),
                            _buildInfoRow('本月预算:', budgetAmount.toStringAsFixed(2)),
                            const SizedBox(height: 8),
                            _buildInfoRow('本月支出:', spent.toStringAsFixed(2)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 如果没有设置预算，显示设置提示
                if (budgetAmount <= 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Color(0xFF4A3427)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '点击右上角「编辑」设置本月预算',
                            style: TextStyle(color: Color(0xFF4A3427)),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isNegative = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: isNegative ? AppColors.pink : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  void _showEditBudgetDialog() {
    final budget = ref.read(budgetProvider);
    _budgetController.text = budget.monthlyBudget > 0
        ? budget.monthlyBudget.toStringAsFixed(0)
        : '';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('设置月预算'),
        content: TextField(
          controller: _budgetController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: '请输入预算金额',
            prefixText: '¥ ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              _saveBudget();
              Navigator.of(context).pop();
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }
}
