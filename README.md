# 🐱 猫猫账本

一款可爱的猫咪风格记账应用，支持 AI 智能记账、数据统计分析、预算管理等功能。

![Flutter](https://img.shields.io/badge/Flutter-3.41.8-blue)
![Dart](https://img.shields.io/badge/Dart-3.11.5-blue)
![License](https://img.shields.io/badge/License-MIT-green)

## ✨ 功能特性

### 📝 记账功能
- **AI 智能记账** - 通过自然语言对话自动识别账单并记录
- **手动记账** - 支持选择分类、输入金额、添加备注
- **批量导入** - 支持微信/支付宝账单导入，AI 自动分类

### 📊 数据统计
- **周/月/年统计** - 折线图展示消费趋势
- **分类统计** - 饼图展示各分类占比
- **排行榜** - 查看支出最多的分类

### 💰 预算管理
- **月预算设置** - 设置每月预算上限
- **进度提醒** - 圆形进度条显示预算使用情况

### 🏷️ 分类管理
- **预设分类** - 餐饮美食、交通出行、休闲娱乐等
- **自定义分类** - 支持添加自定义收支分类
- **AI 智能分类** - 自动识别账单类型

### 📱 其他功能
- **账单管理** - 年账单、月账单视图，支持年月切换
- **批量删除** - 左滑单条删除 + 批量多选删除
- **数据刷新** - 下拉刷新 + 刷新按钮
- **实时更新** - 所有页面数据实时同步

## 🎨 UI 设计

- **风格**: 可爱猫咪手账风格
- **主色调**: 棕色 (#4A3427)
- **背景色**: 奶油色 (#F8F4EE)
- **强调色**: 粉色 (#F7A7A3)
- **图标**: 猫咪账本形象

## 📸 截图

<div style="display: flex; flex-wrap: wrap; gap: 10px;">
  <img src="screenshots/home.png" width="200" alt="首页">
  <img src="screenshots/add.png" width="200" alt="记账">
  <img src="screenshots/statistics.png" width="200" alt="统计">
  <img src="screenshots/budget.png" width="200" alt="预算">
</div>

## 🛠️ 技术栈

| 技术 | 说明 |
|------|------|
| **Flutter** | 3.41.8 + Dart 3.11.5 |
| **状态管理** | flutter_riverpod ^2.4.0 |
| **数据库** | sqlite3 (本地 SQLite) |
| **图表** | fl_chart |
| **网络** | http (OpenAI 兼容 API) |
| **存储** | shared_preferences |
| **文件选择** | file_picker |

## 📦 安装

### 方式一：下载 APK

从 [Releases](https://github.com/your-username/expense-tracker/releases) 页面下载最新 APK。

### 方式二：从源码构建

```bash
# 克隆仓库
git clone https://github.com/your-username/expense-tracker.git
cd expense-tracker

# 安装依赖
flutter pub get

# 运行应用
flutter run
```

### 构建 APK

```bash
# 设置中国镜像（可选，国内用户推荐）
export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"
export PUB_HOSTED_URL="https://pub.flutter-io.cn"

# 构建 release APK
flutter build apk --release --no-tree-shake-icons --android-skip-build-dependency-validation
```

输出路径：`build/app/outputs/flutter-apk/app-release.apk`

## 📁 项目结构

```
lib/
├── core/
│   ├── constants/          # 分类常量
│   ├── database/           # SQLite 数据库层
│   ├── network/            # API 客户端
│   ├── settings/           # 设置服务
│   └── theme/              # 主题配置
├── features/
│   ├── ai_chat/            # AI 聊天模块
│   ├── import/             # CSV/Excel 导入
│   ├── statistics/         # 统计分析
│   └── transactions/       # 交易记录
├── screens/                # 页面
├── widgets/                # 通用组件
└── main.dart               # 应用入口
```

## ⚙️ 配置

### AI 功能配置

1. 打开应用，进入「我的」页面
2. 点击「AI 配置」
3. 输入 API 地址和密钥（支持 OpenAI 兼容格式，如 DeepSeek）
4. 点击「获取模型」选择模型
5. 保存配置

### 支持的 AI 模型

- DeepSeek
- OpenAI GPT
- 其他 OpenAI 兼容 API

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 创建 Pull Request

## 📄 许可证

本项目基于 MIT 许可证 - 详见 [LICENSE](LICENSE) 文件

## 🙏 致谢

- [Flutter](https://flutter.dev/)
- [Riverpod](https://riverpod.dev/)
- [fl_chart](https://pub.dev/packages/fl_chart)
- [sqlite3](https://pub.dev/packages/sqlite3)

---

<p align="center">
  用 ❤️ 和 🐱 打造<br>
  猫猫账本 © 2024
</p>
