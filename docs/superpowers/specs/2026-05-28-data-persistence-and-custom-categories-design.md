# 数据持久化与自定义分类设计

## 概述

改进 expense-tracker 的三个待办项：
1. 预算数据按月持久化到 SQLite
2. 聊天记录持久化（保留 30 天）
3. 支持用户自定义收支分类

三个特性统一采用 SQLite 存储方案，保持架构一致性。

## 数据库 Schema 变更

在 `AppDatabase.initialize()` 中新增三张表：

```sql
-- 预算表：按月存储
CREATE TABLE IF NOT EXISTS budgets (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  year_month TEXT    NOT NULL UNIQUE,  -- '2026-05' 格式
  amount     REAL    NOT NULL,
  created_at TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- 聊天记录表
CREATE TABLE IF NOT EXISTS chat_messages (
  id          INTEGER PRIMARY KEY AUTOINCREMENT,
  role        TEXT    NOT NULL,  -- 'user' | 'assistant' | 'system'
  content     TEXT    NOT NULL,
  is_tracking INTEGER NOT NULL DEFAULT 0,
  created_at  TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- 自定义分类表
CREATE TABLE IF NOT EXISTS custom_categories (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  name       TEXT    NOT NULL,
  type       TEXT    NOT NULL,  -- 'expense' | 'income'
  icon_code  INTEGER NOT NULL,  -- IconData.codePoint
  color      INTEGER NOT NULL,  -- Color.value (ARGB)
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TEXT    NOT NULL DEFAULT (datetime('now'))
);
```

自动清理：`initialize()` 中执行 `DELETE FROM chat_messages WHERE created_at < datetime('now', '-30 days')`。

---

## 1. 预算持久化

### 数据层

`AppDatabase` 新增方法：
- `getBudget(String yearMonth)` → `double?` — 查询指定月份预算
- `setBudget(String yearMonth, double amount)` — 插入或更新预算（UPSERT）
- `getAllBudgets()` → `Map<String, double>` — 获取所有月份预算

### UI 层

`BudgetScreen` 改动：
- 移除 `StateProvider<BudgetSettings>`（内存状态）
- 直接通过 `databaseProvider` 读写 DB
- `_loadBudget()` → 从 DB 读取当月预算
- `_saveBudget()` → 写入 DB 并刷新 UI
- 标题栏显示当前年月（如 `2026-05月预算`），左右箭头切换月份，支持查看历史预算

### 数据流

```
用户输入预算 → BudgetScreen → AppDatabase.setBudget() → SQLite
用户打开页面 → BudgetScreen → AppDatabase.getBudget() → UI 渲染
```

---

## 2. 聊天记录持久化

### 数据层

新增 `ChatMessageData` 数据类（类似 `TransactionData`）：
```dart
class ChatMessageData {
  final int id;
  final String role;
  final String content;
  final bool isTracking;
  final DateTime createdAt;
}
```

`AppDatabase` 新增方法：
- `insertChatMessage(String role, String content, bool isTracking)` → `int`
- `getChatMessages({int limit = 100})` → `List<ChatMessageData>`
- `deleteAllChatMessages()`

`ChatRepository` 新增：
- `saveChatMessage(...)` — 包装 DB 调用
- `loadRecentMessages()` — 加载最近消息
- `clearHistory()` — 清空聊天记录

### UI 层

`ChatNotifier` 改动：
- 构造时从 DB 加载最近消息（limit 100）
- `sendMessage()` 中每条消息（用户 + AI 回复）写入 DB
- `clearChat()` 同时调用 `clearHistory()` 清空 DB

### 数据流

```
用户发送消息 → ChatNotifier → ChatRepository.saveChatMessage() → SQLite
应用启动 → ChatNotifier → ChatRepository.loadRecentMessages() → UI 渲染
清空聊天 → ChatNotifier → ChatRepository.clearHistory() → SQLite
```

### 自动清理

在 `AppDatabase.initialize()` 中执行：
```sql
DELETE FROM chat_messages WHERE created_at < datetime('now', '-30 days');
```

---

## 3. 自定义分类

### 数据层

新增 `CustomCategory` 数据类：
```dart
class CustomCategory {
  final int id;
  final String name;
  final String type;      // 'expense' | 'income'
  final int iconCode;     // IconData.codePoint
  final int color;        // Color.value (ARGB)
  final int sortOrder;
}
```

`AppDatabase` 新增方法：
- `getCustomCategories(String type)` → `List<CustomCategory>`
- `insertCustomCategory(String name, String type, int iconCode, int color)`
- `deleteCustomCategory(int id)`

### 分类合并逻辑

`categories.dart` 改动：
- 保留硬编码的默认分类列表作为 fallback
- 新增 `getAllCategories(String type, AppDatabase db)` 异步方法
- 逻辑：自定义分类排在前面，默认分类追加在后面（避免重复）
- `CategoryConfig` 保持不变，新增 `CustomCategory` 数据类

### UI 层

`AddTransactionSheet` 改动：
- 分类选择区域支持**长按**弹出编辑菜单（编辑名称、删除）
- 底部添加「+ 添加分类」按钮
- 弹出 Dialog 让用户输入分类名、选择图标和颜色
- 预设 20 个常用 Material Icons 供点选

### 图标选择预设

```
restaurant, directions_car, sports_esports, shopping_bag,
home, send, more_horiz, account_balance_wallet,
emoji_events, trending_up, work, card_giftcard,
flight, local_hospital, school, pets,
fitness_center, music_note, coffee, brush
```

### 数据流

```
用户长按分类 → AddTransactionSheet → 弹出编辑菜单 → AppDatabase.deleteCustomCategory()
用户添加分类 → AddTransactionSheet → Dialog → AppDatabase.insertCustomCategory()
加载分类列表 → AddTransactionSheet → AppDatabase.getCustomCategories() + 默认分类合并 → UI
```

---

## 影响范围

| 文件 | 改动类型 |
|------|----------|
| `lib/core/database/app_database.dart` | 新增表定义 + CRUD 方法 |
| `lib/core/constants/categories.dart` | 新增 CustomCategory 类 + 合并逻辑 |
| `lib/features/ai_chat/data/chat_repository.dart` | 新增消息持久化方法 |
| `lib/features/ai_chat/providers/chat_providers.dart` | ChatNotifier 改为持久化 |
| `lib/screens/budget/budget_screen.dart` | 移除 StateProvider，改用 DB |
| `lib/widgets/add_transaction_sheet.dart` | 新增长按编辑 + 添加分类 UI |
