# 数据持久化与自定义分类实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 为 expense-tracker 实现预算按月持久化、聊天记录持久化（30 天）、用户自定义分类三个功能。

**Architecture:** 统一采用 SQLite 存储，在 `AppDatabase` 中新增 budgets、chat_messages、custom_categories 三张表，各功能模块通过 Repository 层访问数据库。

**Tech Stack:** Flutter + Dart, sqlite3, flutter_riverpod, SharedPreferences

---

## 文件结构

| 文件 | 操作 | 职责 |
|------|------|------|
| `lib/core/database/app_database.dart` | 修改 | 新增 3 张表定义 + CRUD 方法 |
| `lib/core/constants/categories.dart` | 修改 | 新增 CustomCategory 类 + 合并逻辑 |
| `lib/features/ai_chat/data/chat_repository.dart` | 修改 | 新增消息持久化方法 |
| `lib/features/ai_chat/providers/chat_providers.dart` | 修改 | ChatNotifier 改为持久化 |
| `lib/screens/budget/budget_screen.dart` | 修改 | 移除 StateProvider，改用 DB |
| `lib/widgets/add_transaction_sheet.dart` | 修改 | 新增长按编辑 + 添加分类 UI |

---

### Task 1: 数据库 Schema 变更

**Files:**
- Modify: `lib/core/database/app_database.dart`

- [ ] **Step 1: 在 initialize() 中新增三张表**

在 `lib/core/database/app_database.dart` 的 `initialize()` 方法中，在现有 `transactions` 表之后添加三张新表：

```dart
Future<void> initialize() async {
  final database = await db;
  database.execute('''
    CREATE TABLE IF NOT EXISTS transactions (
      id         INTEGER PRIMARY KEY AUTOINCREMENT,
      time       TEXT    NOT NULL,
      amount     REAL    NOT NULL,
      title      TEXT    NOT NULL,
      category   TEXT    NOT NULL,
      type       TEXT    NOT NULL,
      source     TEXT    NOT NULL DEFAULT 'manual',
      created_at TEXT    NOT NULL DEFAULT (datetime('now'))
    );
  ''');

  // 新增：预算表
  database.execute('''
    CREATE TABLE IF NOT EXISTS budgets (
      id         INTEGER PRIMARY KEY AUTOINCREMENT,
      year_month TEXT    NOT NULL UNIQUE,
      amount     REAL    NOT NULL,
      created_at TEXT    NOT NULL DEFAULT (datetime('now'))
    );
  ''');

  // 新增：聊天记录表
  database.execute('''
    CREATE TABLE IF NOT EXISTS chat_messages (
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      role        TEXT    NOT NULL,
      content     TEXT    NOT NULL,
      is_tracking INTEGER NOT NULL DEFAULT 0,
      created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
    );
  ''');

  // 新增：自定义分类表
  database.execute('''
    CREATE TABLE IF NOT EXISTS custom_categories (
      id         INTEGER PRIMARY KEY AUTOINCREMENT,
      name       TEXT    NOT NULL,
      type       TEXT    NOT NULL,
      icon_code  INTEGER NOT NULL,
      color      INTEGER NOT NULL,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT    NOT NULL DEFAULT (datetime('now'))
    );
  ''');

  // 自动清理 30 天前的聊天记录
  database.execute("DELETE FROM chat_messages WHERE created_at < datetime('now', '-30 days');");
}
```

- [ ] **Step 2: 验证数据库初始化**

Run: `flutter run -d windows`
Expected: 应用正常启动，无数据库相关报错

- [ ] **Step 3: Commit**

```bash
git add lib/core/database/app_database.dart
git commit -m "feat(db): add budgets, chat_messages, custom_categories tables"
```

---

### Task 2: 预算按月持久化

**Files:**
- Modify: `lib/core/database/app_database.dart` — 新增预算 CRUD 方法
- Modify: `lib/screens/budget/budget_screen.dart` — 改用 DB 读写

- [ ] **Step 1: 在 AppDatabase 中新增预算方法**

在 `lib/core/database/app_database.dart` 的 `AppDatabase` 类中，`deleteTransaction` 方法之后添加：

```dart
// ---------------------------------------------------------------------------
// CRUD – Budgets
// ---------------------------------------------------------------------------

/// 获取指定月份的预算金额。
Future<double?> getBudget(String yearMonth) async {
  final database = await db;
  final result = database.select(
    'SELECT amount FROM budgets WHERE year_month = ${_escape(yearMonth)};',
  );
  if (result.isEmpty) return null;
  return (result.first['amount'] as num).toDouble();
}

/// 插入或更新指定月份的预算（UPSERT）。
Future<void> setBudget(String yearMonth, double amount) async {
  final database = await db;
  database.execute('''
    INSERT INTO budgets (year_month, amount)
    VALUES (${_escape(yearMonth)}, ${_escape(amount)})
    ON CONFLICT(year_month) DO UPDATE SET amount = ${_escape(amount)};
  ''');
}

/// 获取所有月份的预算。
Future<Map<String, double>> getAllBudgets() async {
  final database = await db;
  final result = database.select('SELECT year_month, amount FROM budgets ORDER BY year_month DESC;');
  return {for (final row in result) row['year_month'] as String: (row['amount'] as num).toDouble()};
}
```

- [ ] **Step 2: 修改 BudgetScreen 使用 DB**

替换 `lib/screens/budget/budget_screen.dart` 的完整内容：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../features/transactions/providers/transaction_providers.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  late TextEditingController _budgetController;
  DateTime _currentMonth = DateTime.now();
  double _budgetAmount = 0.0;
  bool _isLoading = true;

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

  String get _yearMonth =>
      '${_currentMonth.year}-${_currentMonth.month.toString().padLeft(2, '0')}';

  Future<void> _loadBudget() async {
    setState(() => _isLoading = true);
    final db = ref.read(databaseProvider);
    final amount = await db.getBudget(_yearMonth);
    if (mounted) {
      setState(() {
        _budgetAmount = amount ?? 0.0;
        _isLoading = false;
      });
      _budgetController.text = _budgetAmount > 0
          ? _budgetAmount.toStringAsFixed(0)
          : '';
    }
  }

  Future<void> _saveBudget() async {
    final amount = double.tryParse(_budgetController.text);
    if (amount != null && amount > 0) {
      final db = ref.read(databaseProvider);
      await db.setBudget(_yearMonth, amount);
      setState(() => _budgetAmount = amount);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('预算已保存')),
        );
      }
    }
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
    _loadBudget();
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
    _loadBudget();
  }

  @override
  Widget build(BuildContext context) {
    final monthlyStatsAsync = ref.watch(monthlyStatsProvider);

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
            IconButton(
              icon: const Icon(Icons.chevron_left, color: Color(0xFF4A3427)),
              onPressed: _previousMonth,
            ),
            Text(
              '${_currentMonth.year}-${_currentMonth.month.toString().padLeft(2, '0')}月预算',
              style: const TextStyle(
                color: Color(0xFF4A3427),
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right, color: Color(0xFF4A3427)),
              onPressed: _nextMonth,
            ),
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : monthlyStatsAsync.when(
              data: (stats) {
                final spent = stats.expense;
                final remaining = _budgetAmount - spent;
                final isOverBudget = remaining < 0 && _budgetAmount > 0;
                final progress = _budgetAmount > 0
                    ? (spent / _budgetAmount).clamp(0.0, 1.0)
                    : 0.0;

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
                                  if (_budgetAmount > 0)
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildInfoRow('剩余预算:', remaining.toStringAsFixed(2), isNegative: isOverBudget),
                                  const Divider(color: AppColors.dividerLight),
                                  _buildInfoRow('本月预算:', _budgetAmount.toStringAsFixed(2)),
                                  const SizedBox(height: 8),
                                  _buildInfoRow('本月支出:', spent.toStringAsFixed(2)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      if (_budgetAmount <= 0)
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
    _budgetController.text = _budgetAmount > 0
        ? _budgetAmount.toStringAsFixed(0)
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
```

- [ ] **Step 3: 验证预算持久化**

Run: `flutter run -d windows`
操作：进入预算页面 → 设置预算 → 关闭应用 → 重新打开 → 进入预算页面
Expected: 预算金额保留，切换月份后各月预算独立

- [ ] **Step 4: Commit**

```bash
git add lib/core/database/app_database.dart lib/screens/budget/budget_screen.dart
git commit -m "feat(budget): persist monthly budgets to SQLite"
```

---

### Task 3: 聊天记录持久化

**Files:**
- Modify: `lib/core/database/app_database.dart` — 新增聊天消息 CRUD 方法
- Modify: `lib/features/ai_chat/data/chat_repository.dart` — 新增持久化方法
- Modify: `lib/features/ai_chat/providers/chat_providers.dart` — ChatNotifier 改为持久化

- [ ] **Step 1: 在 AppDatabase 中新增聊天消息方法**

在 `lib/core/database/app_database.dart` 的 `AppDatabase` 类中，预算方法之后添加：

```dart
// ---------------------------------------------------------------------------
// CRUD – Chat Messages
// ---------------------------------------------------------------------------

class ChatMessageData {
  final int id;
  final String role;
  final String content;
  final bool isTracking;
  final DateTime createdAt;

  ChatMessageData({
    required this.id,
    required this.role,
    required this.content,
    required this.isTracking,
    required this.createdAt,
  });

  factory ChatMessageData.fromRow(Map<String, dynamic> row) {
    return ChatMessageData(
      id: row['id'] as int,
      role: row['role'] as String,
      content: row['content'] as String,
      isTracking: (row['is_tracking'] as int) == 1,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }
}

/// 插入一条聊天消息。返回新行 id。
Future<int> insertChatMessage({
  required String role,
  required String content,
  bool isTracking = false,
}) async {
  final database = await db;
  database.execute('''
    INSERT INTO chat_messages (role, content, is_tracking)
    VALUES (
      ${_escape(role)},
      ${_escape(content)},
      ${_escape(isTracking ? 1 : 0)}
    );
  ''');
  final result = database.select('SELECT last_insert_rowid() AS id;');
  return result.first['id'] as int;
}

/// 获取最近的聊天消息（按时间正序）。
Future<List<ChatMessageData>> getChatMessages({int limit = 100}) async {
  final database = await db;
  final result = database.select(
    'SELECT * FROM chat_messages ORDER BY created_at DESC LIMIT ${_escape(limit)};',
  );
  return result.reversed.map((row) => ChatMessageData.fromRow(row)).toList();
}

/// 清空所有聊天消息。
Future<void> deleteAllChatMessages() async {
  final database = await db;
  database.execute('DELETE FROM chat_messages;');
}
```

- [ ] **Step 2: 修改 ChatRepository**

替换 `lib/features/ai_chat/data/chat_repository.dart` 的完整内容：

```dart
import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import 'prompt_templates.dart';

class ChatRepository {
  final ApiClient _apiClient;
  final AppDatabase _db;

  ChatRepository(this._apiClient, this._db);

  /// Send the conversation to the AI and parse the structured response.
  Future<ChatResponse> sendMessage(List<ApiChatMessage> messages) {
    return _apiClient.chat(
      systemPrompt: systemPrompt,
      messages: messages,
    );
  }

  /// Persist a bill recognised by the AI into the local database.
  Future<int> saveBillData(BillData billData) {
    return _db.insertTransaction(
      time: DateTime.now(),
      amount: billData.amount,
      title: billData.title,
      category: billData.category,
      type: billData.type == '收入' ? 'income' : 'expense',
      source: 'ai_chat',
    );
  }

  /// 保存一条聊天消息到数据库。
  Future<int> saveChatMessage({
    required String role,
    required String content,
    bool isTracking = false,
  }) {
    return _db.insertChatMessage(
      role: role,
      content: content,
      isTracking: isTracking,
    );
  }

  /// 加载最近的聊天消息。
  Future<List<ChatMessageData>> loadRecentMessages({int limit = 100}) {
    return _db.getChatMessages(limit: limit);
  }

  /// 清空聊天记录。
  Future<void> clearHistory() {
    return _db.deleteAllChatMessages();
  }
}
```

- [ ] **Step 3: 修改 ChatNotifier 为持久化**

替换 `lib/features/ai_chat/providers/chat_providers.dart` 的完整内容：

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../screens/settings/ai_config_screen.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../statistics/providers/statistics_providers.dart';
import '../data/chat_repository.dart';

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final apiClientProvider = Provider<ApiClient>((ref) {
  final settingsAsync = ref.watch(settingsServiceProvider);
  return settingsAsync.when(
    data: (settings) => ApiClient(
      baseUrl: settings.apiUrl,
      apiKey: settings.apiKey,
      model: settings.model,
    ),
    loading: () => ApiClient(
      baseUrl: 'https://api.deepseek.com/v1',
      apiKey: '',
      model: 'deepseek-chat',
    ),
    error: (_, __) => ApiClient(
      baseUrl: 'https://api.deepseek.com/v1',
      apiKey: '',
      model: 'deepseek-chat',
    ),
  );
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(
    ref.watch(apiClientProvider),
    ref.watch(databaseProvider),
  );
});

final chatProvider =
    StateNotifierProvider<ChatNotifier, List<ChatUiMessage>>((ref) {
  return ChatNotifier(ref.watch(chatRepositoryProvider), ref);
});

// ---------------------------------------------------------------------------
// Chat UI message model
// ---------------------------------------------------------------------------

class ChatUiMessage {
  final String id;
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final DateTime timestamp;
  final bool isTracking;

  const ChatUiMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.isTracking = false,
  });
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

class ChatNotifier extends StateNotifier<List<ChatUiMessage>> {
  final ChatRepository _repository;
  final Ref _ref;

  ChatNotifier(this._repository, this._ref) : super([]) {
    _loadMessages();
  }

  /// 从数据库加载最近的聊天消息。
  Future<void> _loadMessages() async {
    final messages = await _repository.loadRecentMessages();
    state = messages.map((m) => ChatUiMessage(
      id: m.id.toString(),
      role: m.role,
      content: m.content,
      timestamp: m.createdAt,
      isTracking: m.isTracking,
    )).toList();
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    // Append user message.
    final userMessage = ChatUiMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text.trim(),
      timestamp: DateTime.now(),
    );
    state = [...state, userMessage];

    // 持久化用户消息
    await _repository.saveChatMessage(
      role: 'user',
      content: text.trim(),
    );

    try {
      // Build the API message list (role + content only).
      final apiMessages = state
          .where((m) => m.role == 'user' || m.role == 'assistant')
          .map((m) => ApiChatMessage(role: m.role, content: m.content))
          .toList();

      final response = await _repository.sendMessage(apiMessages);

      // Append AI reply.
      final aiMessage = ChatUiMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'assistant',
        content: response.reply,
        timestamp: DateTime.now(),
        isTracking: response.isTracking,
      );
      state = [...state, aiMessage];

      // 持久化 AI 回复
      await _repository.saveChatMessage(
        role: 'assistant',
        content: response.reply,
        isTracking: response.isTracking,
      );

      // If the AI identified a bill, persist it.
      if (response.isTracking && response.billData != null) {
        await _repository.saveBillData(response.billData!);

        // 刷新交易列表和统计数据
        _ref.invalidate(todayTransactionsProvider);
        _ref.invalidate(monthlyTransactionsProvider);
        _ref.invalidate(monthlyStatsProvider);
        _ref.invalidate(weekStatsProvider);

        final systemMessage = ChatUiMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: 'system',
          content: '已自动为您记录一笔账单',
          timestamp: DateTime.now(),
        );
        state = [...state, systemMessage];

        // 持久化系统消息
        await _repository.saveChatMessage(
          role: 'system',
          content: '已自动为您记录一笔账单',
        );
      }
    } catch (e) {
      String errorMsg;
      final errStr = e.toString();

      if (errStr.contains('API Key 未配置')) {
        errorMsg = '请先在「我的 → AI 配置」中配置 API Key';
      } else if (errStr.contains('SocketException') || errStr.contains('Connection refused')) {
        errorMsg = '无法连接到服务器，请检查网络或 API 地址是否正确';
      } else if (errStr.contains('401') || errStr.contains('Unauthorized')) {
        errorMsg = 'API Key 无效，请检查配置';
      } else if (errStr.contains('429')) {
        errorMsg = '请求过于频繁，请稍后再试';
      } else if (errStr.contains('TimeoutException')) {
        errorMsg = '请求超时，请检查网络连接';
      } else if (errStr.contains('HandshakeException') || errStr.contains('SSL')) {
        errorMsg = 'SSL 连接失败，请检查 API 地址是否使用 https';
      } else {
        errorMsg = '错误: ${errStr.length > 150 ? errStr.substring(0, 150) + '...' : errStr}';
      }

      final errorMessage = ChatUiMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'system',
        content: errorMsg,
        timestamp: DateTime.now(),
      );
      state = [...state, errorMessage];

      // 持久化错误消息
      await _repository.saveChatMessage(
        role: 'system',
        content: errorMsg,
      );
    }
  }

  Future<void> clearChat() async {
    state = [];
    await _repository.clearHistory();
  }
}
```

- [ ] **Step 4: 验证聊天持久化**

Run: `flutter run -d windows`
操作：发送几条聊天消息 → 关闭应用 → 重新打开 → 进入聊天页面
Expected: 之前的聊天记录仍然显示

- [ ] **Step 5: Commit**

```bash
git add lib/core/database/app_database.dart lib/features/ai_chat/data/chat_repository.dart lib/features/ai_chat/providers/chat_providers.dart
git commit -m "feat(chat): persist chat messages to SQLite with 30-day cleanup"
```

---

### Task 4: 自定义分类

**Files:**
- Modify: `lib/core/constants/categories.dart` — 新增 CustomCategory + 合并逻辑
- Modify: `lib/core/database/app_database.dart` — 新增分类 CRUD 方法
- Modify: `lib/widgets/add_transaction_sheet.dart` — 长按编辑 + 添加分类 UI

- [ ] **Step 1: 在 AppDatabase 中新增分类方法**

在 `lib/core/database/app_database.dart` 的 `AppDatabase` 类中，聊天消息方法之后添加：

```dart
// ---------------------------------------------------------------------------
// CRUD – Custom Categories
// ---------------------------------------------------------------------------

class CustomCategoryData {
  final int id;
  final String name;
  final String type;
  final int iconCode;
  final int color;
  final int sortOrder;

  CustomCategoryData({
    required this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.color,
    required this.sortOrder,
  });

  factory CustomCategoryData.fromRow(Map<String, dynamic> row) {
    return CustomCategoryData(
      id: row['id'] as int,
      name: row['name'] as String,
      type: row['type'] as String,
      iconCode: row['icon_code'] as int,
      color: row['color'] as int,
      sortOrder: row['sort_order'] as int,
    );
  }
}

/// 获取指定类型的自定义分类。
Future<List<CustomCategoryData>> getCustomCategories(String type) async {
  final database = await db;
  final result = database.select(
    'SELECT * FROM custom_categories WHERE type = ${_escape(type)} ORDER BY sort_order ASC;',
  );
  return result.map((row) => CustomCategoryData.fromRow(row)).toList();
}

/// 插入自定义分类。
Future<int> insertCustomCategory({
  required String name,
  required String type,
  required int iconCode,
  required int color,
}) async {
  final database = await db;
  database.execute('''
    INSERT INTO custom_categories (name, type, icon_code, color)
    VALUES (
      ${_escape(name)},
      ${_escape(type)},
      ${_escape(iconCode)},
      ${_escape(color)}
    );
  ''');
  final result = database.select('SELECT last_insert_rowid() AS id;');
  return result.first['id'] as int;
}

/// 删除自定义分类。
Future<void> deleteCustomCategory(int id) async {
  final database = await db;
  database.execute('DELETE FROM custom_categories WHERE id = ${_escape(id)};');
}
```

- [ ] **Step 2: 修改 categories.dart**

替换 `lib/core/constants/categories.dart` 的完整内容：

```dart
import 'package:flutter/material.dart';
import '../database/app_database.dart';

class CategoryConfig {
  final String name;
  final IconData icon;
  final Color color;

  const CategoryConfig(this.name, this.icon, this.color);
}

// 默认支出分类
const List<CategoryConfig> defaultExpenseCategories = [
  CategoryConfig('餐饮美食', Icons.restaurant, Color(0xFFF7A7A3)),
  CategoryConfig('交通出行', Icons.directions_car, Color(0xFFA9D98D)),
  CategoryConfig('休闲娱乐', Icons.sports_esports, Color(0xFFF3C84B)),
  CategoryConfig('日用百货', Icons.shopping_bag, Color(0xFFF7A7A3)),
  CategoryConfig('住房物业', Icons.home, Color(0xFFA9D98D)),
  CategoryConfig('转账红包', Icons.send, Color(0xFFF3C84B)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];

// 默认收入分类
const List<CategoryConfig> defaultIncomeCategories = [
  CategoryConfig('工资薪水', Icons.account_balance_wallet, Color(0xFFA9D98D)),
  CategoryConfig('奖金', Icons.emoji_events, Color(0xFFF3C84B)),
  CategoryConfig('投资理财', Icons.trending_up, Color(0xFFA9D98D)),
  CategoryConfig('兼职副业', Icons.work, Color(0xFFF3C84B)),
  CategoryConfig('红包', Icons.card_giftcard, Color(0xFFF7A7A3)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];

// 可选图标列表（预设 20 个常用 Material Icons）
const List<IconData> availableIcons = [
  Icons.restaurant,
  Icons.directions_car,
  Icons.sports_esports,
  Icons.shopping_bag,
  Icons.home,
  Icons.send,
  Icons.more_horiz,
  Icons.account_balance_wallet,
  Icons.emoji_events,
  Icons.trending_up,
  Icons.work,
  Icons.card_giftcard,
  Icons.flight,
  Icons.local_hospital,
  Icons.school,
  Icons.pets,
  Icons.fitness_center,
  Icons.music_note,
  Icons.coffee,
  Icons.brush,
];

// 可选颜色列表
const List<Color> availableColors = [
  Color(0xFFF7A7A3),
  Color(0xFFA9D98D),
  Color(0xFFF3C84B),
  Color(0xFFA89888),
  Color(0xFFB8D4E3),
  Color(0xFFD4A5D0),
  Color(0xFFF7C59F),
  Color(0xFF9ED4C3),
];

/// 获取合并后的分类列表（自定义分类在前，默认分类在后）。
Future<List<CategoryConfig>> getAllCategories(
  String type,
  AppDatabase db,
) async {
  final customList = await db.getCustomCategories(type);
  final defaults = type == 'expense'
      ? defaultExpenseCategories
      : defaultIncomeCategories;

  final customCategories = customList.map((c) => CategoryConfig(
    c.name,
    IconData(c.iconCode, fontFamily: 'MaterialIcons'),
    Color(c.color),
  )).toList();

  // 去重：如果自定义分类名称与默认分类相同，默认分类不显示
  final customNames = customCategories.map((c) => c.name).toSet();
  final filteredDefaults = defaults.where((c) => !customNames.contains(c.name)).toList();

  return [...customCategories, ...filteredDefaults];
}
```

- [ ] **Step 3: 修改 AddTransactionSheet 支持长按编辑和添加分类**

替换 `lib/widgets/add_transaction_sheet.dart` 的完整内容：

```dart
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
                // 删除旧的，插入新的（简化实现）
                final db = ref.read(databaseProvider);
                final type = _type == TransactionType.expense ? 'expense' : 'income';
                final customList = await db.getCustomCategories(type);
                final match = customList.where((c) => c.name == cat.name);
                if (match.isNotEmpty) {
                  await db.deleteCustomCategory(match.first.id);
                  await db.insertCustomCategory(
                    name: newName,
                    type: type,
                    iconCode: cat.icon.codePoint,
                    color: cat.color.value,
                  );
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
```

- [ ] **Step 4: 验证自定义分类**

Run: `flutter run -d windows`
操作：
1. 打开记账弹窗 → 长按某个分类 → 验证弹出编辑/删除菜单
2. 点击「添加」按钮 → 输入名称、选择图标和颜色 → 验证分类添加成功
3. 关闭应用 → 重新打开 → 验证自定义分类保留
Expected: 自定义分类正常工作，重启后保留

- [ ] **Step 5: Commit**

```bash
git add lib/core/constants/categories.dart lib/core/database/app_database.dart lib/widgets/add_transaction_sheet.dart
git commit -m "feat(categories): support custom categories with long-press edit"
```

---

### Task 5: 最终验证

- [ ] **Step 1: 全量功能测试**

Run: `flutter run -d windows`

测试清单：
1. **预算**：设置预算 → 切换月份 → 验证各月预算独立 → 关闭重启 → 验证预算保留
2. **聊天**：发送消息 → 关闭重启 → 验证聊天记录保留 → 清空聊天 → 验证 DB 清空
3. **分类**：添加自定义分类 → 长按编辑/删除 → 关闭重启 → 验证分类保留
4. **记账**：使用自定义分类记账 → 验证交易记录正确

- [ ] **Step 2: Commit（如有修复）**

```bash
git add -A
git commit -m "fix: resolve issues found during final verification"
```
