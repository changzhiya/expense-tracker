import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/categories.dart';
import '../core/theme/app_colors.dart';
import '../features/transactions/providers/transaction_providers.dart';
import '../features/statistics/providers/statistics_providers.dart';

enum TransactionType { expense, income }

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key});

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  TransactionType _type = TransactionType.expense;
  String _category = '餐饮美食';
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  List<CategoryConfig> _categories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoadingCategories = true);
    final db = ref.read(databaseProvider);
    final type = _type == TransactionType.expense ? 'expense' : 'income';
    final categories = await getAllCategories(type, db);
    if (mounted) {
      setState(() {
        _categories = categories;
        _isLoadingCategories = false;
        // 确保当前选中的分类在列表中
        if (!_categories.any((c) => c.name == _category)) {
          _category = _categories.isNotEmpty ? _categories.first.name : '';
        }
      });
    }
  }

  void _switchType(TransactionType type) {
    setState(() {
      _type = type;
      _category = type == TransactionType.expense ? '餐饮美食' : '工资薪水';
    });
    _loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // 顶部拖动条
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textMuted,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // 收支切换
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildToggleButton('支出', TransactionType.expense),
                const SizedBox(width: 20),
                _buildToggleButton('收入', TransactionType.income),
              ],
            ),
          ),

          // 可滚动内容区域
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // 分类选择
                  if (_isLoadingCategories)
                    const SizedBox(
                      height: 120,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    SizedBox(
                      height: 120,
                      child: GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          childAspectRatio: 1,
                        ),
                        itemCount: _categories.length + 1, // +1 for add button
                        itemBuilder: (context, index) {
                          if (index == _categories.length) {
                            // 添加分类按钮
                            return GestureDetector(
                              onTap: _showAddCategoryDialog,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: AppColors.textMuted),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.add, color: AppColors.textMuted, size: 20),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    '添加',
                                    style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            );
                          }

                          final cat = _categories[index];
                          final isSelected = _category == cat.name;
                          return GestureDetector(
                            onTap: () => setState(() => _category = cat.name),
                            onLongPress: () => _showCategoryOptions(cat),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  cat.icon,
                                  color: isSelected ? AppColors.primary : AppColors.textMuted,
                                  size: 28,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  cat.name,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected ? AppColors.primary : AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                  // 金额输入
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                      decoration: const InputDecoration(
                        prefixText: '¥ ',
                        prefixStyle: TextStyle(
                          fontSize: 36,
                          color: AppColors.textPrimary,
                        ),
                        hintText: '0.00',
                        border: InputBorder.none,
                      ),
                    ),
                  ),

                  // 备注输入
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: _titleController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        hintText: '添加备注...',
                        border: InputBorder.none,
                      ),
                    ),
                  ),

                  // 日期选择
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, color: AppColors.textMuted, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 确认按钮
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text('确认记账'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton(String label, TransactionType type) {
    final isSelected = _type == type;
    return GestureDetector(
      onTap: () => _switchType(type),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.background,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  void _showCategoryOptions(CategoryConfig cat) {
    // 检查是否为默认分类（不可删除）
    final type = _type == TransactionType.expense ? 'expense' : 'income';
    final defaults = type == 'expense' ? defaultExpenseCategories : defaultIncomeCategories;
    final isDefault = defaults.any((d) => d.name == cat.name);

    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('编辑名称'),
              onTap: () {
                Navigator.pop(context);
                _showEditCategoryDialog(cat);
              },
            ),
            if (!isDefault)
              ListTile(
                leading: const Icon(Icons.delete, color: AppColors.pink),
                title: const Text('删除分类', style: TextStyle(color: AppColors.pink)),
                onTap: () async {
                  Navigator.pop(context);
                  final db = ref.read(databaseProvider);
                  // 查找自定义分类 ID
                  final customList = await db.getCustomCategories(type);
                  final match = customList.where((c) => c.name == cat.name);
                  if (match.isNotEmpty) {
                    await db.deleteCustomCategory(match.first.id);
                    _loadCategories();
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showEditCategoryDialog(CategoryConfig cat) {
    final controller = TextEditingController(text: cat.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('编辑分类名称'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '输入分类名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty && newName != cat.name) {
                final db = ref.read(databaseProvider);
                final type = _type == TransactionType.expense ? 'expense' : 'income';
                final customList = await db.getCustomCategories(type);
                // 检查新名称是否已被其他自定义分类占用
                final duplicate = customList.where((c) => c.name == newName);
                if (duplicate.isNotEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('该分类名称已存在')),
                    );
                  }
                  return;
                }
                // 按 ID 原地更新，保留事务中的分类引用
                final match = customList.where((c) => c.name == cat.name);
                if (match.isNotEmpty) {
                  await db.updateCustomCategory(match.first.id, newName);
                }
                _loadCategories();
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  void _showAddCategoryDialog() {
    final nameController = TextEditingController();
    int selectedIconIndex = 0;
    int selectedColorIndex = 0;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('添加分类'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(hintText: '输入分类名称'),
                ),
                const SizedBox(height: 16),
                const Text('选择图标', style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(availableIcons.length, (index) {
                    final isSelected = selectedIconIndex == index;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedIconIndex = index),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withOpacity(0.2)
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(8),
                          border: isSelected
                              ? Border.all(color: AppColors.primary, width: 2)
                              : null,
                        ),
                        child: Icon(
                          availableIcons[index],
                          color: isSelected ? AppColors.primary : AppColors.textMuted,
                          size: 22,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                const Text('选择颜色', style: TextStyle(fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(availableColors.length, (index) {
                    final isSelected = selectedColorIndex == index;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedColorIndex = index),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: availableColors[index],
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: AppColors.primary, width: 3)
                              : null,
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final db = ref.read(databaseProvider);
                final type = _type == TransactionType.expense ? 'expense' : 'income';
                // 检查分类名是否已存在
                final existing = await db.getCustomCategories(type);
                if (existing.any((c) => c.name == name)) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('该分类名称已存在')),
                    );
                  }
                  return;
                }
                await db.insertCustomCategory(
                  name: name,
                  type: type,
                  iconCode: availableIcons[selectedIconIndex].codePoint,
                  color: availableColors[selectedColorIndex].value,
                );
                if (mounted) Navigator.pop(context);
                _loadCategories();
              },
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }

    await ref.read(transactionRepositoryProvider).insertTransaction(
      time: _selectedDate,
      amount: amount,
      title: _titleController.text.isEmpty ? _category : _titleController.text,
      category: _category,
      type: _type == TransactionType.expense ? 'expense' : 'income',
      source: 'manual',
    );

    // 刷新交易列表和统计数据
    ref.invalidate(todayTransactionsProvider);
    ref.invalidate(monthlyTransactionsProvider);
    ref.invalidate(weekTransactionsProvider);
    ref.invalidate(monthlyStatsProvider);
    ref.invalidate(weekStatsProvider);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('记账成功')),
      );
    }
  }
}
