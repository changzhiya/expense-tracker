# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

智能记账 App（AI Smart Expense Tracker）— 基于 Flutter 的记账应用，支持 AI 智能记账、数据统计分析、预算管理等功能。

## Tech Stack

- **Framework**: Flutter 3.41.8 + Dart 3.11.5
- **State Management**: flutter_riverpod ^2.4.0
- **Database**: sqlite3 (本地 SQLite 数据库)
- **Charts**: fl_chart (折线图、饼图)
- **Network**: http (OpenAI 兼容 API 调用)
- **Storage**: shared_preferences (设置持久化)
- **File Picker**: file_picker (CSV 导入)

## Project Structure

```
lib/
├── core/
│   ├── constants/          # 分类常量 (categories.dart)
│   ├── database/           # SQLite 数据库层 (app_database.dart)
│   │   └── tables/         # 数据表定义
│   ├── network/            # API 客户端 (api_client.dart)
│   ├── settings/           # 设置服务 (settings_service.dart)
│   └── theme/              # 主题配置 (app_colors.dart, app_theme.dart)
├── features/
│   ├── ai_chat/            # AI 聊天模块
│   │   ├── data/           # ChatRepository
│   │   └── providers/      # chat_providers.dart
│   ├── import/             # CSV 导入功能
│   ├── statistics/         # 统计分析模块
│   │   ├── data/           # StatisticsRepository
│   │   └── providers/      # statistics_providers.dart
│   └── transactions/       # 交易记录模块
│       ├── data/           # TransactionRepository
│       └── providers/      # transaction_providers.dart
├── screens/
│   ├── home_screen.dart    # 首页（交易列表、时间切换）
│   ├── ai_chat/            # AI 聊天界面
│   ├── bills/              # 账单页面（年/月视图）
│   ├── budget/             # 预算管理页面
│   ├── settings/           # 设置页面（AI 配置）
│   └── statistics/         # 统计图表页面
├── widgets/
│   ├── add_transaction_sheet.dart  # 记账弹窗
│   ├── bottom_nav_bar.dart         # 底部导航栏
│   └── category_icon.dart          # 分类图标组件
└── main.dart               # 应用入口
```

## Key Features

1. **AI 智能记账**: 通过自然语言对话自动识别账单并记录
2. **手动记账**: 支持选择分类、输入金额、添加备注
3. **数据统计**: 周/月/年折线图，支出排行榜
4. **账单管理**: 年账单、月账单视图，支持年月切换
5. **预算管理**: 设置月预算，圆形进度条显示使用情况
6. **实时更新**: 所有页面数据实时同步

## UI Design

- **风格**: 日式手账风格（奶油色纸张背景 #F8F4EE，棕色主色调 #4A3427）
- **卡片圆角**: 28px
- **按钮圆角**: 18px
- **主色调**: AppColors.primary (#4A3427)
- **背景色**: AppColors.background (#F8F4EE)

## Data Flow

1. **交易记录**: 用户输入 → TransactionRepository → SQLite 数据库
2. **AI 记账**: 用户消息 → ChatRepository → DeepSeek API → 自动保存
3. **统计数据**: 数据库查询 → StatisticsRepository → Provider → UI
4. **设置持久化**: SharedPreferences 存储 API 配置

## Development Notes

- 使用 Riverpod 进行状态管理，Provider 自动刷新 UI
- 数据库使用 sqlite3 包直接操作，不使用 ORM
- AI 接口兼容 OpenAI 格式，支持 DeepSeek 等模型
- 所有时间筛选功能基于 selectedDateProvider 实现

## User Preferences

- **语言**: 使用中文交流，代码注释也使用中文
- **工作流**: 严格遵循 superpowers 插件的工作流程
- **开发模式**: 偏好快速迭代，先实现功能再优化
- **测试**: 运行 `flutter run -d windows` 进行测试
