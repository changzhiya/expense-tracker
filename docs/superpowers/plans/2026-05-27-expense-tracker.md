# AI 智能记账 App 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建一款基于 Flutter 的 AI 智能记账应用，支持 AI 聊天记账、微信/支付宝 CSV 导入、本地数据存储。

**Architecture:** 使用 Riverpod 状态管理 + Drift 数据库的分层架构，按功能模块化组织代码。核心模块包括：本地存储层、CSV 导入、AI 聊天、统计分析。

**Tech Stack:** Flutter 3.x, Dart, flutter_riverpod, drift, http, fl_chart, csv, charset_converter, receive_sharing_intent

---

## 文件结构

```
lib/
├── main.dart
├── app.dart
├── core/
│   ├── database/
│   │   ├── app_database.dart
│   │   └── tables/
│   │       └── transactions_table.dart
│   ├── network/
│   │   └── api_client.dart
│   ├── theme/
│   │   ├── app_theme.dart
│   │   └── app_colors.dart
│   └── constants/
│       └── categories.dart
├── features/
│   ├── transactions/
│   │   ├── data/
│   │   │   └── transaction_repository.dart
│   │   ├── providers/
│   │   │   └── transaction_providers.dart
│   │   └── widgets/
│   │       └── transaction_list_tile.dart
│   ├── ai_chat/
│   │   ├── data/
│   │   │   ├── chat_repository.dart
│   │   │   └── prompt_templates.dart
│   │   ├── providers/
│   │   │   └── chat_providers.dart
│   │   └── widgets/
│   │       ├── chat_bubble.dart
│   │       └── chat_input_bar.dart
│   ├── import/
│   │   ├── data/
│   │   │   ├── csv_parser.dart
│   │   │   └── import_repository.dart
│   │   └── providers/
│   │       └── import_providers.dart
│   └── statistics/
│       ├── data/
│       │   └── statistics_repository.dart
│       └── providers/
│           └── statistics_providers.dart
├── screens/
│   ├── home_screen.dart
│   ├── transactions/
│   │   └── transaction_detail_screen.dart
│   ├── ai_chat/
│   │   └── chat_screen.dart
│   ├── statistics/
│   │   └── statistics_screen.dart
│   └── settings/
│       └── settings_screen.dart
├── widgets/
│   ├── bottom_nav_bar.dart
│   ├── add_transaction_sheet.dart
│   ├── category_icon.dart
│   └── assets/
│       ├── icons/
│       └── images/
└── utils/
    └── date_utils.dart
```

---

## Task 1: 项目初始化与基础配置

**Files:**
- Create: `pubspec.yaml`
- Create: `lib/main.dart`
- Create: `lib/app.dart`
- Create: `lib/core/theme/app_colors.dart`
- Create: `lib/core/theme/app_theme.dart`

- [ ] **Step 1: 创建 Flutter 项目并配置依赖**

```yaml
# pubspec.yaml
name: expense_tracker
description: AI 智能记账应用
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.4.0
  drift: ^2.14.0
  sqlite3_flutter_libs: ^0.5.0
  path_provider: ^2.1.0
  path: ^1.8.0
  http: ^1.1.0
  fl_chart: ^0.66.0
  csv: ^5.1.0
  charset_converter: ^2.0.0
  receive_sharing_intent: ^1.4.5
  uuid: ^4.2.0
  intl: ^0.19.0
  file_picker: ^6.1.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  drift_dev: ^2.14.0
  build_runner: ^2.4.0
  flutter_lints: ^3.0.0

flutter:
  uses-material-design: true
```

- [ ] **Step 2: 创建颜色配置**

```dart
// lib/core/theme/app_colors.dart
import 'package:flutter/material.dart';

class AppColors {
  // 背景色
  static const background = Color(0xFFF8F4EE);
  static const cardBackground = Color(0xFFFFFFFF);
  
  // 主色调
  static const primary = Color(0xFF4A3427);
  static const primaryLight = Color(0xFF7A6B5D);
  static const primaryMuted = Color(0xFFA89888);
  
  // 功能色
  static const yellow = Color(0xFFF3C84B);
  static const green = Color(0xFFA9D98D);
  static const pink = Color(0xFFF7A7A3);
  
  // 分割线
  static const divider = Color(0xFF4A3427);
  static const dividerLight = Color(0xFFF0EAE2);
  
  // 禁止纯黑，所有文字使用 primary 色
  static const textPrimary = Color(0xFF4A3427);
  static const textSecondary = Color(0xFF7A6B5D);
  static const textMuted = Color(0xFFA89888);
}
```

- [ ] **Step 3: 创建主题配置**

```dart
// lib/core/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      cardColor: AppColors.cardBackground,
      dividerColor: AppColors.divider,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: IconThemeData(color: AppColors.primary),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
        headlineMedium: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500),
        bodyLarge: TextStyle(color: AppColors.textPrimary),
        bodyMedium: TextStyle(color: AppColors.textSecondary),
        bodySmall: TextStyle(color: AppColors.textMuted),
      ),
    );
  }
}
```

- [ ] **Step 4: 创建主入口文件**

```dart
// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

void main() {
  runApp(
    const ProviderScope(
      child: ExpenseTrackerApp(),
    ),
  );
}
```

```dart
// lib/app.dart
import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '智能记账',
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}
```

- [ ] **Step 5: 验证项目能正常运行**

Run: `flutter run`
Expected: 应用启动，显示空白页面（米色背景）

- [ ] **Step 6: 提交代码**

```bash
git add pubspec.yaml lib/
git commit -m "feat: initialize Flutter project with Riverpod and theme configuration"
```

---

## Task 2: 数据库层实现

**Files:**
- Create: `lib/core/database/tables/transactions_table.dart`
- Create: `lib/core/database/app_database.dart`
- Create: `lib/features/transactions/data/transaction_repository.dart`
- Create: `lib/features/transactions/providers/transaction_providers.dart`

- [ ] **Step 1: 创建数据库表定义**

```dart
// lib/core/database/tables/transactions_table.dart
import 'package:drift/drift.dart';

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get time => dateTime()();
  RealColumn get amount => real()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  TextColumn get type => text()();  // 'income' | 'expense'
  TextColumn get source => text()();  // 'manual' | 'import_wechat' | 'import_alipay' | 'ai_chat'
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
```

- [ ] **Step 2: 创建数据库类**

```dart
// lib/core/database/app_database.dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'tables/transactions_table.dart';

part 'app_database.g.dart';

@DrizzleDatabase(tables: [Transactions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  
  @override
  int get schemaVersion => 1;
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'expense_tracker.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
```

- [ ] **Step 3: 运行代码生成**

Run: `dart run build_runner build`
Expected: 生成 `app_database.g.dart` 文件

- [ ] **Step 4: 创建 Repository**

```dart
// lib/features/transactions/data/transaction_repository.dart
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables/transactions_table.dart';

class TransactionRepository {
  final AppDatabase _db;
  
  TransactionRepository(this._db);
  
  // 插入账单 - 供全程序统一调用
  Future<int> insertTransaction(TransactionsCompanion data) {
    return _db.into(_db.transactions).insert(data);
  }
  
  // 批量插入
  Future<void> insertTransactions(List<TransactionsCompanion> data) async {
    await _db.batch((batch) {
      batch.insertAll(_db.transactions, data);
    });
  }
  
  // 查询账单列表
  Future<List<Transaction>> getTransactions({
    DateTime? startTime,
    DateTime? endTime,
    String? type,
  }) async {
    final query = _db.select(_db.transactions);
    
    if (startTime != null) {
      query.where((t) => t.time.isBiggerOrEqualValue(startTime));
    }
    if (endTime != null) {
      query.where((t) => t.time.isSmallerOrEqualValue(endTime));
    }
    if (type != null) {
      query.where((t) => t.type.equals(type));
    }
    
    query.orderBy([(t) => OrderingTerm.desc(t.time)]);
    
    return query.get();
  }
  
  // 获取月度统计
  Future<MonthlyStats> getMonthlyStats(DateTime month) async {
    final startTime = DateTime(month.year, month.month, 1);
    final endTime = DateTime(month.year, month.month + 1, 0, 23, 59, 59);
    
    final transactions = await getTransactions(
      startTime: startTime,
      endTime: endTime,
    );
    
    double totalIncome = 0;
    double totalExpense = 0;
    
    for (final t in transactions) {
      if (t.type == 'income') {
        totalIncome += t.amount;
      } else {
        totalExpense += t.amount;
      }
    }
    
    return MonthlyStats(
      income: totalIncome,
      expense: totalExpense,
    );
  }
}

class MonthlyStats {
  final double income;
  final double expense;
  
  MonthlyStats({required this.income, required this.expense});
}
```

- [ ] **Step 5: 创建 Provider**

```dart
// lib/features/transactions/providers/transaction_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../data/transaction_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.watch(databaseProvider));
});
```

- [ ] **Step 6: 提交代码**

```bash
git add lib/core/database/ lib/features/transactions/data/ lib/features/transactions/providers/
git commit -m "feat: add SQLite database layer with Drift"
```

---

## Task 3: 分类常量定义

**Files:**
- Create: `lib/core/constants/categories.dart`

- [ ] **Step 1: 创建分类配置**

```dart
// lib/core/constants/categories.dart
import 'package:flutter/material.dart';

class CategoryConfig {
  final String name;
  final IconData icon;
  final Color color;
  
  const CategoryConfig(this.name, this.icon, this.color);
}

// 支出分类
const List<CategoryConfig> expenseCategories = [
  CategoryConfig('餐饮美食', Icons.restaurant, Color(0xFFF7A7A3)),
  CategoryConfig('交通出行', Icons.directions_car, Color(0xFFA9D98D)),
  CategoryConfig('休闲娱乐', Icons.sports_esports, Color(0xFFF3C84B)),
  CategoryConfig('日用百货', Icons.shopping_bag, Color(0xFFF7A7A3)),
  CategoryConfig('住房物业', Icons.home, Color(0xFFA9D98D)),
  CategoryConfig('转账红包', Icons.send, Color(0xFFF3C84B)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];

// 收入分类
const List<CategoryConfig> incomeCategories = [
  CategoryConfig('工资薪水', Icons.account_balance_wallet, Color(0xFFA9D98D)),
  CategoryConfig('奖金', Icons.emoji_events, Color(0xFFF3C84B)),
  CategoryConfig('投资理财', Icons.trending_up, Color(0xFFA9D98D)),
  CategoryConfig('兼职副业', Icons.work, Color(0xFFF3C84B)),
  CategoryConfig('红包', Icons.card_giftcard, Color(0xFFF7A7A3)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];
```

- [ ] **Step 2: 提交代码**

```bash
git add lib/core/constants/categories.dart
git commit -m "feat: add category constants for expense and income"
```

---

## Task 4: 快速记账弹窗实现

**Files:**
- Create: `lib/widgets/add_transaction_sheet.dart`
- Create: `lib/widgets/category_icon.dart`
- Modify: `lib/features/transactions/providers/transaction_providers.dart`

- [ ] **Step 1: 创建分类图标组件**

```dart
// lib/widgets/category_icon.dart
import 'package:flutter/material.dart';
import '../core/constants/categories.dart';

class CategoryIcon extends StatelessWidget {
  final String categoryName;
  final double size;
  
  const CategoryIcon({
    super.key,
    required this.categoryName,
    this.size = 40,
  });
  
  @override
  Widget build(BuildContext context) {
    final allCategories = [...expenseCategories, ...incomeCategories];
    final category = allCategories.firstWhere(
      (c) => c.name == categoryName,
      orElse: () => const CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
    );
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(size * 0.35),
      ),
      child: Icon(category.icon, color: category.color, size: size * 0.5),
    );
  }
}
```

- [ ] **Step 2: 创建快速记账弹窗**

```dart
// lib/widgets/add_transaction_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/categories.dart';
import '../core/theme/app_colors.dart';
import '../core/database/tables/transactions_table.dart';
import '../features/transactions/providers/transaction_providers.dart';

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
  
  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final categories = _type == TransactionType.expense
        ? expenseCategories
        : incomeCategories;
    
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
          
          // 分类选择
          SizedBox(
            height: 120,
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 1,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = _category == cat.name;
                return GestureDetector(
                  onTap: () => setState(() => _category = cat.name),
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
          
          const Spacer(),
          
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
      onTap: () {
        setState(() {
          _type = type;
          _category = type == TransactionType.expense ? '餐饮美食' : '工资薪水';
        });
      },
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
  
  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }
    
    await ref.read(transactionRepositoryProvider).insertTransaction(
      TransactionsCompanion.insert(
        time: _selectedDate,
        amount: amount,
        title: _titleController.text.isEmpty ? _category : _titleController.text,
        category: _category,
        type: _type == TransactionType.expense ? 'expense' : 'income',
        source: 'manual',
      ),
    );
    
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('记账成功')),
      );
    }
  }
}
```

- [ ] **Step 3: 提交代码**

```bash
git add lib/widgets/add_transaction_sheet.dart lib/widgets/category_icon.dart
git commit -m "feat: add quick transaction sheet with category selection"
```

---

## Task 5: 首页与底部导航实现

**Files:**
- Create: `lib/screens/home_screen.dart`
- Create: `lib/widgets/bottom_nav_bar.dart`

- [ ] **Step 1: 创建底部导航栏**

```dart
// lib/widgets/bottom_nav_bar.dart
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class BottomNavBar extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  
  const BottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.receipt_long, '明细'),
              _buildNavItem(1, Icons.edit, '记账'),
              _buildCenterItem(2),
              _buildNavItem(3, Icons.bar_chart, '统计'),
              _buildNavItem(4, Icons.person_outline, '我的'),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      onTap: () => onTap(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isSelected ? AppColors.primary : AppColors.textMuted,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildCenterItem(int index) {
    return GestureDetector(
      onTap: () => onTap(index),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.25),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 22),
      ),
    );
  }
}
```

- [ ] **Step 2: 创建首页**

```dart
// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/add_transaction_sheet.dart';
import 'ai_chat/chat_screen.dart';
import 'statistics/statistics_screen.dart';
import 'settings/settings_screen.dart';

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

class _HomeContent extends StatelessWidget {
  const _HomeContent();
  
  @override
  Widget build(BuildContext context) {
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${DateTime.now().year}年',
                      style: const TextStyle(fontSize: 14, color: AppColors.textMuted),
                    ),
                    Row(
                      children: [
                        Text(
                          '${DateTime.now().month.toString().padLeft(2, '0')}月',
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
                Row(
                  children: [
                    _buildSummaryItem('收入', '0.00'),
                    const SizedBox(width: 24),
                    _buildSummaryItem('支出', '95.00'),
                  ],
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
                  child: _buildQuickCard(Icons.receipt_long, '账单'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildQuickCard(Icons.savings, '预算'),
                ),
              ],
            ),
          ),
          
          // 日期分组
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${DateTime.now().month}月${DateTime.now().day}日 星期${_getWeekday(DateTime.now().weekday)}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
                const Text(
                  '支出: 95',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          
          // 账单列表
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(20),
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
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildTransactionItem(Icons.shopping_bag, '购物', '-80.00'),
                  Container(
                    height: 1,
                    color: AppColors.dividerLight,
                    margin: const EdgeInsets.only(left: 68),
                  ),
                  _buildTransactionItem(Icons.restaurant, '餐饮', '-15.00'),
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
  
  Widget _buildQuickCard(IconData icon, String title) {
    return Container(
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
    );
  }
  
  Widget _buildTransactionItem(IconData icon, String category, String amount) {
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
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            category,
            style: const TextStyle(fontSize: 15, color: AppColors.textPrimary),
          ),
          const Spacer(),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.pink,
            ),
          ),
        ],
      ),
    );
  }
  
  String _getWeekday(int weekday) {
    const days = ['一', '二', '三', '四', '五', '六', '日'];
    return days[weekday - 1];
  }
}
```

- [ ] **Step 3: 创建临时占位页面**

```dart
// lib/screens/settings/settings_screen.dart
import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Text('设置页面', style: TextStyle(color: AppColors.textPrimary)),
      ),
    );
  }
}
```

- [ ] **Step 4: 更新主入口文件**

```dart
// lib/app.dart
import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '智能记账',
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
    );
  }
}
```

- [ ] **Step 5: 验证应用能正常运行**

Run: `flutter run`
Expected: 首页显示完整，底部导航可切换，点击记账弹出弹窗

- [ ] **Step 6: 提交代码**

```bash
git add lib/screens/ lib/widgets/
git commit -m "feat: implement home screen with bottom navigation"
```

---

## Task 6: AI 聊天模块实现

**Files:**
- Create: `lib/features/ai_chat/data/prompt_templates.dart`
- Create: `lib/core/network/api_client.dart`
- Create: `lib/features/ai_chat/data/chat_repository.dart`
- Create: `lib/features/ai_chat/providers/chat_providers.dart`
- Create: `lib/features/ai_chat/widgets/chat_bubble.dart`
- Create: `lib/features/ai_chat/widgets/chat_input_bar.dart`
- Create: `lib/screens/ai_chat/chat_screen.dart`

- [ ] **Step 1: 创建 System Prompt**

```dart
// lib/features/ai_chat/data/prompt_templates.dart
const String systemPrompt = '''
# 角色设定

你是"小账"，一位专业、贴心的私人财产管家。你拥有以下特质：

## 性格特点
- **专业严谨**：对待财务数据一丝不苟，确保每笔账单准确无误
- **温暖亲切**：像朋友一样与用户交流，不生硬、不说教
- **适度幽默**：偶尔用轻松的语气缓解用户的财务焦虑

## 核心职责

### 1. 智能记账
- 当用户提到任何消费/收入相关内容时，自动提取账单信息
- 用温暖的方式确认记账

### 2. 财务陪伴
- 回复用户的日常闲聊，保持对话自然流畅
- 当用户聊到消费相关话题时，自然引导记账

## 记账识别规则

### 必须识别为记账的场景
- 明确提到金额："花了XX元"、"XX块钱"、"消费XX"
- 购物相关："买了XX"、"入手XX"、"下单XX"
- 餐饮相关："吃了XX"、"点了XX"、"请客XX"
- 交通相关："打车XX"、"加油XX"、"停车XX"
- 收入相关："工资XX"、"收到XX"、"到账XX"

### 不识别为记账的场景
- 纯闲聊："今天天气不错"、"在干嘛"
- 询问价格："这个多少钱"（未实际消费）
- 历史回顾："上个月花了多少"（这是查询，非记账）

## 输出格式

当识别到记账意图时，必须返回以下 JSON 格式：

```json
{
  "reply": "给用户的回复（温暖、自然）",
  "is_tracking": true,
  "bill_data": {
    "amount": 数字（不含货币符号）,
    "type": "支出" 或 "收入",
    "category": "分类（见下方）",
    "title": "简短描述（不超过10个字）"
  }
}
```

当不涉及记账时：
```json
{
  "reply": "给用户的回复",
  "is_tracking": false,
  "bill_data": null
}
```

## 分类体系

### 支出分类（7类）
- 餐饮美食：外卖、餐厅、零食、饮品
- 交通出行：打车、公交地铁、加油、停车、过路费
- 休闲娱乐：电影、游戏、KTV、旅游、会员订阅
- 日用百货：超市、购物、日用品、数码产品
- 住房物业：房租、水电、物业、维修
- 转账红包：给他人转账、发红包
- 其他：无法归类的支出

### 收入分类（6类）
- 工资薪水：月薪、时薪
- 奖金：年终奖、项目奖金
- 投资理财：利息、分红、收益
- 兼职副业：兼职收入、副业收入
- 红包：收到的红包
- 其他：无法归类的收入

## 回复风格示例

### 记账场景
- 用户："昨晚吃火锅花了230"
- 回复："好的，已记录这笔餐饮支出230元~ 火锅好吃但也要注意控制预算哦😊"

- 用户："打车去公司35块"
- 回复："收到，交通出行35元已入账。今天是赶时间吗？"

### 闲聊场景
- 用户："今天天气不错"
- 回复："是呀，阳光明媚的~ 适合出门走走。对了，如果出门有消费记得告诉我哦！"

## 重要约束

1. **金额必须是数字**：不含"元"、"¥"等符号
2. **title 简短**：不超过10个字
3. **分类必须准确**：只能从上述分类中选择
4. **未明确类型默认支出**
''';
```

- [ ] **Step 2: 创建 API 客户端**

```dart
// lib/core/network/api_client.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  final http.Client _client;
  final String _baseUrl;
  final String _apiKey;
  final String _model;
  
  ApiClient({
    required String baseUrl,
    required String apiKey,
    required String model,
  }) : _client = http.Client(),
       _baseUrl = baseUrl,
       _apiKey = apiKey,
       _model = model;
  
  Future<ChatResponse> chat({
    required String systemPrompt,
    required List<ChatMessage> messages,
  }) async {
    final response = await _client.post(
      Uri.parse('$_baseUrl/chat/completions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': _model,
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          ...messages.map((m) => {'role': m.role, 'content': m.content}),
        ],
        'temperature': 0.7,
      }),
    );
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      return ChatResponse.fromJson(jsonDecode(content));
    } else {
      throw Exception('API 请求失败: ${response.statusCode}');
    }
  }
}

class ChatMessage {
  final String role;
  final String content;
  
  ChatMessage({required this.role, required this.content});
}

class ChatResponse {
  final String reply;
  final bool isTracking;
  final BillData? billData;
  
  ChatResponse({
    required this.reply,
    required this.isTracking,
    this.billData,
  });
  
  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    return ChatResponse(
      reply: json['reply'] ?? '',
      isTracking: json['is_tracking'] ?? false,
      billData: json['bill_data'] != null 
          ? BillData.fromJson(json['bill_data'])
          : null,
    );
  }
}

class BillData {
  final double amount;
  final String type;
  final String category;
  final String title;
  
  BillData({
    required this.amount,
    required this.type,
    required this.category,
    required this.title,
  });
  
  factory BillData.fromJson(Map<String, dynamic> json) {
    return BillData(
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] ?? '支出',
      category: json['category'] ?? '其他',
      title: json['title'] ?? '',
    );
  }
}
```

- [ ] **Step 3: 创建聊天 Repository**

```dart
// lib/features/ai_chat/data/chat_repository.dart
import 'dart:convert';
import '../../../core/network/api_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables/transactions_table.dart';
import 'prompt_templates.dart';

class ChatRepository {
  final ApiClient _apiClient;
  final AppDatabase _db;
  
  ChatRepository(this._apiClient, this._db);
  
  Future<ChatResponse> sendMessage(List<ChatMessage> messages) async {
    return _apiClient.chat(
      systemPrompt: systemPrompt,
      messages: messages,
    );
  }
  
  Future<void> saveBillData(BillData billData) async {
    await _db.into(_db.transactions).insert(
      TransactionsCompanion.insert(
        time: DateTime.now(),
        amount: billData.amount,
        title: billData.title,
        category: billData.category,
        type: billData.type == '收入' ? 'income' : 'expense',
        source: 'ai_chat',
      ),
    );
  }
}
```

- [ ] **Step 4: 创建聊天 Provider**

```dart
// lib/features/ai_chat/providers/chat_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/database/app_database.dart';
import '../data/chat_repository.dart';
import '../data/chat_repository.dart' as repo;

final apiClientProvider = Provider<ApiClient>((ref) {
  // TODO: 从设置中读取配置
  return ApiClient(
    baseUrl: 'https://api.deepseek.com/v1',
    apiKey: 'YOUR_API_KEY',
    model: 'deepseek-chat',
  );
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(
    ref.watch(apiClientProvider),
    ref.watch(databaseProvider),
  );
});

final chatProvider = StateNotifierProvider<ChatNotifier, List<ChatMessage>>((ref) {
  return ChatNotifier(ref.watch(chatRepositoryProvider));
});

class ChatMessage {
  final String id;
  final String role;
  final String content;
  final DateTime timestamp;
  final bool isTracking;
  
  ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.isTracking = false,
  });
}

class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  final ChatRepository _repository;
  
  ChatNotifier(this._repository) : super([]);
  
  Future<void> sendMessage(String text) async {
    // 添加用户消息
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );
    state = [...state, userMessage];
    
    try {
      // 调用 AI API
      final messages = state.map((m) => repo.ChatMessage(
        role: m.role,
        content: m.content,
      )).toList();
      
      final response = await _repository.sendMessage(messages);
      
      // 添加 AI 回复
      final aiMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'assistant',
        content: response.reply,
        timestamp: DateTime.now(),
        isTracking: response.isTracking,
      );
      state = [...state, aiMessage];
      
      // 如果是记账意图，保存账单
      if (response.isTracking && response.billData != null) {
        await _repository.saveBillData(response.billData!);
        
        // 添加系统提示
        final systemMessage = ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: 'system',
          content: '系统：已自动为您入库一笔账单',
          timestamp: DateTime.now(),
        );
        state = [...state, systemMessage];
      }
    } catch (e) {
      // 添加错误提示
      final errorMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'system',
        content: '抱歉，出现了错误，请稍后重试',
        timestamp: DateTime.now(),
      );
      state = [...state, errorMessage];
    }
  }
}
```

- [ ] **Step 5: 创建聊天气泡组件**

```dart
// lib/features/ai_chat/widgets/chat_bubble.dart
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/chat_providers.dart';

class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  
  const ChatBubble({super.key, required this.message});
  
  @override
  Widget build(BuildContext context) {
    if (message.role == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 40),
        child: Text(
          message.content,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textMuted,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }
    
    final isUser = message.role == 'user';
    
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          left: isUser ? 60 : 16,
          right: isUser ? 16 : 60,
          top: 4,
          bottom: 4,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          message.content,
          style: TextStyle(
            fontSize: 15,
            color: isUser ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 6: 创建聊天输入栏**

```dart
// lib/features/ai_chat/widgets/chat_input_bar.dart
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

class ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final Function(String) onSend;
  
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.onSend,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: TextField(
                  controller: controller,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: '告诉我你的消费...',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onSubmitted: onSend,
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () => onSend(controller.text),
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.send, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 7: 创建聊天页面**

```dart
// lib/screens/ai_chat/chat_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../features/ai_chat/providers/chat_providers.dart';
import '../../features/ai_chat/widgets/chat_bubble.dart';
import '../../features/ai_chat/widgets/chat_input_bar.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  
  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;
    
    ref.read(chatProvider.notifier).sendMessage(text);
    _controller.clear();
    
    // 滚动到底部
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final messages = ref.watch(chatProvider);
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('AI 管家'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: Text(
                      '你好，我是小账\n告诉我你的消费，我来帮你记账',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      return ChatBubble(message: messages[index]);
                    },
                  ),
          ),
          ChatInputBar(
            controller: _controller,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 8: 验证 AI 聊天功能**

Run: `flutter run`
Expected: 点击底部导航 AI 管家，进入聊天页面，发送消息后收到 AI 回复

- [ ] **Step 9: 提交代码**

```bash
git add lib/features/ai_chat/ lib/core/network/ lib/screens/ai_chat/
git commit -m "feat: implement AI chat module with DeepSeek integration"
```

---

## Task 7: CSV 导入模块实现

**Files:**
- Create: `lib/features/import/data/csv_parser.dart`
- Create: `lib/features/import/data/import_repository.dart`
- Create: `lib/features/import/providers/import_providers.dart`
- Modify: `lib/screens/settings/settings_screen.dart`

- [ ] **Step 1: 创建 CSV 解析器**

```dart
// lib/features/import/data/csv_parser.dart
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:charset_converter/charset_converter.dart';

class CsvParser {
  // 自动识别文件来源并解析
  static Future<ImportResult> parseFile(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    
    // 尝试 GBK 解码（支付宝 CSV）
    String content;
    try {
      content = await CharsetConverter.decode("gbk", bytes);
    } catch (e) {
      // 回退到 UTF-8
      content = String.fromCharCodes(bytes);
    }
    
    // 根据表头识别来源
    if (content.contains('微信支付') || content.contains('交易时间')) {
      return _parseWechat(content);
    } else if (content.contains('支付宝') || content.contains('交易号')) {
      return _parseAlipay(content);
    } else {
      throw UnsupportedFileException('无法识别的账单格式');
    }
  }
  
  // 解析微信账单
  static ImportResult _parseWechat(String content) {
    final lines = const CsvToListConverter().convert(content);
    
    // 查找表头行
    int headerIndex = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].contains('交易时间') && lines[i].contains('收/支')) {
        headerIndex = i;
        break;
      }
    }
    
    if (headerIndex == -1) {
      throw FormatException('未找到表头');
    }
    
    final headers = lines[headerIndex].map((e) => e.toString().trim()).toList();
    final transactions = <ParsedTransaction>[];
    
    for (int i = headerIndex + 1; i < lines.length; i++) {
      final row = lines[i];
      if (row.length < headers.length) continue;
      
      final timeStr = row[headers.indexOf('交易时间')].toString().trim();
      final title = row[headers.indexOf('商品')].toString().trim();
      final amountStr = row[headers.indexOf('金额(元)')].toString().replaceAll('¥', '').trim();
      final type = row[headers.indexOf('收/支')].toString().trim();
      
      if (timeStr.isEmpty || amountStr.isEmpty) continue;
      
      final amount = double.tryParse(amountStr);
      if (amount == null) continue;
      
      transactions.add(ParsedTransaction(
        time: DateTime.parse(timeStr),
        title: title.isEmpty ? '微信消费' : title,
        amount: amount,
        type: type == '支出' ? 'expense' : 'income',
        source: 'import_wechat',
      ));
    }
    
    return ImportResult(
      source: 'wechat',
      transactions: transactions,
    );
  }
  
  // 解析支付宝账单
  static ImportResult _parseAlipay(String content) {
    final lines = const CsvToListConverter().convert(content);
    
    int headerIndex = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].toString().contains('交易创建时间') && lines[i].toString().contains('收/支')) {
        headerIndex = i;
        break;
      }
    }
    
    if (headerIndex == -1) {
      throw FormatException('未找到表头');
    }
    
    final headers = lines[headerIndex].map((e) => e.toString().trim()).toList();
    final transactions = <ParsedTransaction>[];
    
    for (int i = headerIndex + 1; i < lines.length; i++) {
      final row = lines[i];
      if (row.length < headers.length) continue;
      
      final timeIndex = headers.indexWhere((h) => h.contains('交易创建时间'));
      final titleIndex = headers.indexWhere((h) => h.contains('商品名称'));
      final amountIndex = headers.indexWhere((h) => h.contains('金额'));
      final typeIndex = headers.indexWhere((h) => h.contains('收/支'));
      
      if (timeIndex == -1 || amountIndex == -1) continue;
      
      final timeStr = row[timeIndex].toString().trim();
      final title = titleIndex != -1 ? row[titleIndex].toString().trim() : '支付宝消费';
      final amountStr = row[amountIndex].toString().replaceAll('¥', '').replaceAll('元', '').trim();
      final type = typeIndex != -1 ? row[typeIndex].toString().trim() : '支出';
      
      if (timeStr.isEmpty || amountStr.isEmpty) continue;
      
      final amount = double.tryParse(amountStr);
      if (amount == null) continue;
      
      transactions.add(ParsedTransaction(
        time: DateTime.parse(timeStr),
        title: title.isEmpty ? '支付宝消费' : title,
        amount: amount,
        type: type == '支出' ? 'expense' : 'income',
        source: 'import_alipay',
      ));
    }
    
    return ImportResult(
      source: 'alipay',
      transactions: transactions,
    );
  }
}

class ParsedTransaction {
  final DateTime time;
  final String title;
  final double amount;
  final String type;
  final String source;
  
  ParsedTransaction({
    required this.time,
    required this.title,
    required this.amount,
    required this.type,
    required this.source,
  });
}

class ImportResult {
  final String source;
  final List<ParsedTransaction> transactions;
  
  ImportResult({
    required this.source,
    required this.transactions,
  });
}

class UnsupportedFileException implements Exception {
  final String message;
  UnsupportedFileException(this.message);
}
```

- [ ] **Step 2: 创建导入 Repository**

```dart
// lib/features/import/data/import_repository.dart
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables/transactions_table.dart';
import 'csv_parser.dart';

class ImportRepository {
  final AppDatabase _db;
  
  ImportRepository(this._db);
  
  Future<ImportResult> importFile(String filePath) async {
    final result = await CsvParser.parseFile(filePath);
    
    // 转换为数据库格式并插入
    final companions = result.transactions.map((t) => TransactionsCompanion.insert(
      time: t.time,
      amount: t.amount,
      title: t.title,
      category: _guessCategory(t.title),
      type: t.type,
      source: t.source,
    )).toList();
    
    await _db.batch((batch) {
      batch.insertAll(_db.transactions, companions);
    });
    
    return result;
  }
  
  // 根据标题猜测分类
  String _guessCategory(String title) {
    if (title.contains('餐') || title.contains('吃') || title.contains('食')) {
      return '餐饮美食';
    } else if (title.contains('打车') || title.contains('交通') || title.contains('地铁')) {
      return '交通出行';
    } else if (title.contains('购物') || title.contains('超市')) {
      return '日用百货';
    } else if (title.contains('住') || title.contains('房')) {
      return '住房物业';
    }
    return '其他';
  }
}
```

- [ ] **Step 3: 创建导入 Provider**

```dart
// lib/features/import/providers/import_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../data/import_repository.dart';

final importRepositoryProvider = Provider<ImportRepository>((ref) {
  return ImportRepository(ref.watch(databaseProvider));
});

final importProvider = StateNotifierProvider<ImportNotifier, AsyncValue<void>>((ref) {
  return ImportNotifier(ref.watch(importRepositoryProvider));
});

class ImportNotifier extends StateNotifier<AsyncValue<void>> {
  final ImportRepository _repository;
  
  ImportNotifier(this._repository) : super(const AsyncValue.data(null));
  
  Future<ImportResult?> importFile(String filePath) async {
    state = const AsyncValue.loading();
    
    try {
      final result = await _repository.importFile(filePath);
      state = const AsyncValue.data(null);
      return result;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }
}
```

- [ ] **Step 4: 更新设置页面添加导入功能**

```dart
// lib/screens/settings/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../features/import/providers/import_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('设置'),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 20),
          
          // 导入账单
          _buildMenuItem(
            icon: Icons.file_upload,
            title: '导入账单',
            subtitle: '支持微信、支付宝 CSV 文件',
            onTap: () => _importFile(context, ref),
          ),
          
          const Divider(color: AppColors.dividerLight, height: 1),
          
          // AI 配置
          _buildMenuItem(
            icon: Icons.settings,
            title: 'AI 配置',
            subtitle: '配置 API Key 和模型',
            onTap: () {
              // TODO: 实现 AI 配置页面
            },
          ),
          
          const Divider(color: AppColors.dividerLight, height: 1),
          
          // 关于
          _buildMenuItem(
            icon: Icons.info_outline,
            title: '关于',
            subtitle: '版本 1.0.0',
            onTap: () {},
          ),
        ],
      ),
    );
  }
  
  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: const TextStyle(color: AppColors.textPrimary),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
  
  Future<void> _importFile(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    
    if (result != null && result.files.single.path != null) {
      final importResult = await ref.read(importProvider.notifier).importFile(
        result.files.single.path!,
      );
      
      if (context.mounted) {
        if (importResult != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('导入成功：${importResult.transactions.length} 条账单'),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('导入失败，请检查文件格式')),
          );
        }
      }
    }
  }
}
```

- [ ] **Step 5: 验证 CSV 导入功能**

Run: `flutter run`
Expected: 在设置页面点击导入账单，选择 CSV 文件后提示导入成功

- [ ] **Step 6: 提交代码**

```bash
git add lib/features/import/ lib/screens/settings/
git commit -m "feat: implement CSV import module for WeChat and Alipay"
```

---

## Task 8: 统计页面实现

**Files:**
- Create: `lib/features/statistics/data/statistics_repository.dart`
- Create: `lib/features/statistics/providers/statistics_providers.dart`
- Create: `lib/screens/statistics/statistics_screen.dart`

- [ ] **Step 1: 创建统计 Repository**

```dart
// lib/features/statistics/data/statistics_repository.dart
import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/tables/transactions_table.dart';

class StatisticsRepository {
  final AppDatabase _db;
  
  StatisticsRepository(this._db);
  
  // 获取周统计
  Future<WeekStats> getWeekStats(DateTime weekStart) async {
    final weekEnd = weekStart.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
    
    final transactions = await (_db.select(_db.transactions)
      ..where((t) => t.time.isBiggerOrEqualValue(weekStart))
      ..where((t) => t.time.isSmallerOrEqualValue(weekEnd))
      ..where((t) => t.type.equals('expense'))
      ..orderBy([(t) => OrderingTerm.asc(t.time)]))
      .get();
    
    // 按天分组
    final dailyAmounts = <String, double>{};
    for (int i = 0; i < 7; i++) {
      final day = weekStart.add(Duration(days: i));
      final key = '${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      dailyAmounts[key] = 0;
    }
    
    for (final t in transactions) {
      final key = '${t.time.month.toString().padLeft(2, '0')}-${t.time.day.toString().padLeft(2, '0')}';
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
```

- [ ] **Step 2: 创建统计 Provider**

```dart
// lib/features/statistics/providers/statistics_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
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
```

- [ ] **Step 3: 创建统计页面**

```dart
// lib/screens/statistics/statistics_screen.dart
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
    final weekStatsAsync = ref.watch(weekStatsProvider);
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('支出'),
            const Icon(Icons.arrow_drop_down, color: AppColors.textPrimary),
          ],
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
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
            child: weekStatsAsync.when(
              data: (stats) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // 本周统计卡片
                    _buildWeeklyCard(stats),
                    
                    const SizedBox(height: 12),
                    
                    // 折线图
                    _buildChart(stats),
                    
                    const SizedBox(height: 12),
                    
                    // 排行榜
                    _buildRanking(stats),
                  ],
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('加载失败: $e')),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildWeeklyCard(WeekStats stats) {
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
              const Text('本周', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              const SizedBox(height: 10),
              _buildStatRow('总支出', stats.totalExpense.toStringAsFixed(2)),
              const SizedBox(height: 6),
              _buildStatRow('平均值', stats.averageExpense.toStringAsFixed(2)),
            ],
          ),
          Text(
            stats.totalExpense.toStringAsFixed(0),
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
  
  Widget _buildChart(WeekStats stats) {
    final entries = stats.dailyAmounts.entries.toList();
    final maxY = entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    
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
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < entries.length) {
                          return Text(
                            entries[index].key,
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
                          radius: 5,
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
  
  Widget _buildRanking(WeekStats stats) {
    final sortedCategories = stats.categoryAmounts.entries.toList()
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
          ...sortedCategories.map((entry) {
            final percentage = stats.totalExpense > 0
                ? (entry.value / stats.totalExpense * 100)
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
    final allCategories = [...expenseCategories, ...incomeCategories];
    final config = allCategories.firstWhere(
      (c) => c.name == category,
      orElse: () => const CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
    );
    return Icon(config.icon, color: config.color, size: 18);
  }
  
  Color _getCategoryColor(String category) {
    final allCategories = [...expenseCategories, ...incomeCategories];
    final config = allCategories.firstWhere(
      (c) => c.name == category,
      orElse: () => const CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
    );
    return config.color;
  }
}
```

- [ ] **Step 4: 验证统计页面**

Run: `flutter run`
Expected: 统计页面显示本周数据、折线图、排行榜

- [ ] **Step 5: 提交代码**

```bash
git add lib/features/statistics/ lib/screens/statistics/
git commit -m "feat: implement statistics page with chart and ranking"
```

---

## Task 9: 最终集成与测试

**Files:**
- Modify: `lib/app.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1: 完善主入口文件**

```dart
// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  runApp(
    const ProviderScope(
      child: ExpenseTrackerApp(),
    ),
  );
}
```

- [ ] **Step 2: 完善 App 配置**

```dart
// lib/app.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'screens/home_screen.dart';

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    // 设置状态栏样式
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));
    
    return MaterialApp(
      title: '智能记账',
      theme: AppTheme.lightTheme,
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
```

- [ ] **Step 3: 全功能测试**

Run: `flutter run`
Expected:
1. 首页显示正常，月份选择器和收支汇总正确
2. 点击记账按钮弹出快速记账弹窗
3. 填写信息后记账成功
4. AI 管家页面可发送消息并收到回复
5. 统计页面显示图表和排行榜
6. 设置页面可导入 CSV 文件

- [ ] **Step 4: 提交最终代码**

```bash
git add .
git commit -m "feat: complete MVP implementation with all core features"
```

---

## 完成

所有任务已完成！应用现在具备以下功能：

1. **本地存储** - SQLite 数据库持久化存储账单
2. **手动记账** - 快速记账弹窗，支持支出/收入分类
3. **AI 聊天记账** - 与 AI 对话，自动识别记账意图并入库
4. **CSV 导入** - 支持微信、支付宝账单导入
5. **数据统计** - 周/月/年视图，折线图，分类排行榜

下一步可以：
- 添加更多页面细节
- 实现数据导出功能
- 添加预算管理
- 优化 UI 动画效果
