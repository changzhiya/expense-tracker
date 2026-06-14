# AI 智能记账 App 设计文档

## 概述

一款基于 Flutter 的 AI 智能记账应用，支持 AI 聊天记账、微信/支付宝 CSV 导入、本地数据存储。

## 技术栈

- **框架**: Flutter 3.x + Dart
- **状态管理**: flutter_riverpod
- **数据库**: drift (SQLite 封装)
- **网络请求**: http + dio
- **图表**: fl_chart
- **CSV 解析**: csv + charset_converter (GBK 支持)
- **分享**: receive_sharing_intent

## 项目结构

```
lib/
├── main.dart
├── app.dart
│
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
│
├── features/
│   ├── transactions/
│   │   ├── data/
│   │   │   └── transaction_repository.dart
│   │   ├── providers/
│   │   │   └── transaction_providers.dart
│   │   └── widgets/
│   │       └── transaction_list_tile.dart
│   │
│   ├── ai_chat/
│   │   ├── data/
│   │   │   ├── chat_repository.dart
│   │   │   └── prompt_templates.dart
│   │   ├── providers/
│   │   │   └── chat_providers.dart
│   │   └── widgets/
│   │       ├── chat_bubble.dart
│   │       └── chat_input_bar.dart
│   │
│   ├── import/
│   │   ├── data/
│   │   │   ├── csv_parser.dart
│   │   │   └── import_repository.dart
│   │   └── providers/
│   │       └── import_providers.dart
│   │
│   └── statistics/
│       ├── data/
│       │   └── statistics_repository.dart
│       └── providers/
│           └── statistics_providers.dart
│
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
│
├── widgets/
│   ├── bottom_nav_bar.dart
│   ├── add_transaction_sheet.dart
│   ├── category_icon.dart
│   └── assets/          # 素材库
│       ├── icons/
│       └── images/
│
└── utils/
    └── date_utils.dart
```

## 模块设计

### 模块 1: 本地存储层 (Drift)

#### 表结构

```dart
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get time => dateTime()();
  RealColumn get amount => real()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  TextColumn get type => text()();          // 'income' | 'expense'
  TextColumn get source => text()();        // 'manual' | 'import_wechat' | 'import_alipay' | 'ai_chat'
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
```

#### Repository 接口

```dart
class TransactionRepository {
  Future<int> insertTransaction(TransactionCompanion data);
  Future<List<Transaction>> getTransactions({
    DateTime? startTime,
    DateTime? endTime,
    String? type,
  });
  Future<MonthlyStats> getMonthlyStats(DateTime month);
}
```

### 模块 2: CSV 导入

#### 解析规则

| 字段 | 微信 CSV | 支付宝 CSV |
|------|----------|------------|
| 时间 | 交易时间 | 交易创建时间 |
| 标题 | 商品 | 商品名称 |
| 金额 | 金额(元) | 金额（元）|
| 收支 | 收/支 | 收/支 |
| 编码 | UTF-8 | GBK |

#### 导入流程

1. 用户触发导入（系统分享 / App 内手动选择）
2. `CsvParser.parseFile(filePath)` 自动识别微信/支付宝
3. 提取账单数据 → `List<ParsedTransaction>`
4. 批量插入 `TransactionRepository.insertTransactions()`
5. 显示导入结果（成功 N 条，跳过 M 条）

### 模块 3: AI 聊天

#### System Prompt (精简版)

```
你是"小账"，一位专业、贴心的私人财产管家。

## 核心职责
1. 智能记账：识别消费/收入意图，自动提取账单信息
2. 财务陪伴：回复日常闲聊，保持对话自然流畅

## 记账识别规则
- 必须识别："花了XX元"、"买了XX"、"收到XX"
- 不识别：纯闲聊、询问价格、历史回顾

## 输出格式
{
  "reply": "给用户的回复",
  "is_tracking": true/false,
  "bill_data": {
    "amount": 数字,
    "type": "支出" 或 "收入",
    "category": "分类",
    "title": "简短描述"
  }
}

## 分类体系
支出：餐饮美食、交通出行、休闲娱乐、日用百货、住房物业、转账红包、其他
收入：工资薪水、奖金、投资理财、兼职副业、红包、其他
```

#### 前端执行器

1. 渲染用户气泡
2. 调用 AI API
3. 渲染 AI 气泡
4. 如果 `is_tracking: true` → 调用 `insertTransaction()` → 渲染系统提示

### 模块 4: UI 设计

#### 设计风格

**风格关键词**: Japanese notebook UI, Healing app, Hand drawn, Diary style, Sticker illustration, Cream paper texture

#### 配色方案

| 用途 | 色值 | 说明 |
|------|------|------|
| 页面背景 | `#F8F4EE` | 奶油纸张质感 |
| 卡片背景 | `#FFFFFF` | 白色 |
| 主色/文字 | `#4A3427` | 深咖色，禁止纯黑 |
| 黄色强调 | `#F3C84B` | 活力点缀 |
| 绿色/收入 | `#A9D98D` | 自然清新 |
| 粉色/支出 | `#F7A7A3` | 温柔柔和 |
| 线条/分割 | `#4A3427` | 深咖色 |

#### UI 规则

| 元素 | 数值 | 说明 |
|------|------|------|
| 卡片圆角 | `28px` | 柔和圆润 |
| 按钮圆角 | `18px` | 适中弧度 |
| 阴影 | 低透明度 + 大模糊 | 柔和阴影，如 `0 4px 20px rgba(74, 52, 39, 0.08)` |
| 线条颜色 | `#4A3427` | 深咖色分割线 |
| 文字颜色 | `#4A3427` | 禁止使用纯黑 `#000000` |

#### 底部导航

| Tab | 图标 | 页面 |
|-----|------|------|
| 明细 | 📋 | 账单列表 |
| 记账 | 📝 | 弹出快速记账弹窗 |
| AI管家 | 💬 | 聊天页面 (圆形深咖色突出) |
| 统计 | 📊 | 数据统计 |
| 我的 | 👤 | 设置/导入/导出 |

#### 素材库结构

```
widgets/assets/
├── icons/
│   ├── categories/          # 分类图标 (手绘风格)
│   │   ├── expense/
│   │   │   ├── food.png
│   │   │   ├── transport.png
│   │   │   ├── entertainment.png
│   │   │   ├── shopping.png
│   │   │   ├── housing.png
│   │   │   ├── transfer.png
│   │   │   └── other.png
│   │   └── income/
│   │       ├── salary.png
│   │       ├── bonus.png
│   │       ├── investment.png
│   │       ├── freelance.png
│   │       ├── gift.png
│   │       └── other.png
│   ├── nav/                 # 导航图标 (手绘风格)
│   │   ├── home.png
│   │   ├── add.png
│   │   ├── ai.png
│   │   ├── stats.png
│   │   └── profile.png
│   └── ui/                  # UI 图标 (手绘风格)
│       ├── calendar.png
│       ├── budget.png
│       ├── heart.png
│       └── sticker_*.png    # 贴纸风格装饰元素
├── images/
│   ├── illustrations/       # 手绘插画
│   │   ├── empty_state.png
│   │   ├── success.png
│   │   └── loading.png
│   └── textures/            # 纹理背景
│       └── paper_texture.png
└── lottie/                  # 动画
    ├── success.json
    └── loading.json
```

## 数据流向

```
UI (Screen/Widget)
    ↓ 调用
Provider (StateNotifier)
    ↓ 调用
Repository (业务逻辑)
    ↓ 调用
Database/API (数据源)
```

## 错误处理

- **CSV 编码错误**: GBK 解码失败 → 尝试 UTF-8
- **CSV 格式错误**: 跳过无效行，记录跳过数量
- **AI API 错误**: 返回纯文字回复，不触发记账
- **数据库错误**: 显示友好错误提示

## MVP 范围

- [x] 本地 SQLite 存储
- [x] 微信/支付宝 CSV 导入
- [x] AI 聊天记账 (DeepSeek API)
- [x] 基础手动记账 (快速弹窗)
- [x] 5 个页面 UI
- [x] 统计页面 (周/月/年 + 折线图 + 排行榜)

## 不在 MVP 范围

- 云端同步
- 用户账号系统
- 数据导出
- 预算管理
- 多设备支持
