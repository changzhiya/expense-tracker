# Excel 导入与 AI 自动分类设计

## 概述

新增 Excel (.xlsx) 账单导入功能，导入后 AI 自动分类记账。当前已有 CSV 导入功能，本设计扩展支持 Excel 格式并用 AI 替代简单的关键词匹配分类。

## 核心流程

```
用户选择 Excel 文件 → 解析 .xlsx → 提取账单列表 → AI 批量分类 → 批量入库
```

---

## 1. Excel 解析层

**新建文件**：`lib/features/import/data/excel_parser.dart`

- 使用 `syncfusion_flutter_xlsio` 解析 .xlsx 文件
- 复用现有的 `ParsedTransaction` 和 `ImportResult` 数据结构
- 自动识别微信/支付宝 Excel 格式（通过表头关键词匹配）
- 微信 Excel 表头：交易时间、商品、金额(元)、收/支
- 支付宝 Excel 表头：交易创建时间、商品名称、金额、收/支

```dart
class ExcelParser {
  static Future<ImportResult> parseFile(String filePath) async {
    // 读取文件字节
    // 用 syncfusion 打开工作簿
    // 读取第一个 sheet
    // 识别表头行（微信/支付宝）
    // 提取交易数据 → List<ParsedTransaction>
    // 返回 ImportResult
  }
}
```

### 依赖

在 `pubspec.yaml` 中添加：
```yaml
dependencies:
  syncfusion_flutter_xlsio: ^28.0.0
```

---

## 2. AI 分类层

**新建文件**：`lib/features/import/data/ai_category_service.dart`

- 接收 `List<ParsedTransaction>`，批量调用 AI 分类
- 构造 prompt：列出所有账单标题，要求 AI 返回 JSON 分类映射
- 使用现有的 `ApiClient` 调用 AI
- 解析 AI 返回的 JSON，将分类结果合并回 `ParsedTransaction` 列表
- 失败时回退到关键词匹配（复用现有的 `_guessCategory` 逻辑）
- 若 AI 未配置（无 API Key），自动回退到关键词匹配，不阻塞导入流程

### AI Prompt 设计

```
请为以下账单分类，返回 JSON 格式：
{"categories": [{"index": 0, "category": "餐饮美食"}, ...]}

账单列表：
0. 瑞幸咖啡
1. 滴滴出行
2. 盒马鲜生
...

可选支出分类：餐饮美食、交通出行、休闲娱乐、日用百货、住房物业、转账红包、其他
可选收入分类：工资薪水、奖金、投资理财、兼职副业、红包、其他
```

### 分类映射

```dart
class AiCategoryService {
  final ApiClient _apiClient;

  /// 批量分类账单。返回 index → category 的映射。
  Future<Map<int, String>> categorize(List<ParsedTransaction> transactions);

  /// 关键词匹配回退。
  static String fallbackCategory(String title);
}
```

---

## 3. 导入流程与进度

**改动文件**：
- `lib/features/import/data/import_repository.dart` — 扩展支持 Excel + AI 分类
- `lib/features/import/providers/import_providers.dart` — 添加分阶段进度状态
- `lib/screens/settings/settings_screen.dart` — 文件选择器支持 .csv 和 .xlsx

### 导入流程

```
1. 用户选择文件（.csv 或 .xlsx）
2. 根据扩展名路由到 CsvParser 或 ExcelParser
3. 解析完成 → 通知 UI "解析完成，共 N 条账单"
4. 调用 AiCategoryService 批量分类 → 通知 UI "AI 分类中..."
5. 分类完成 → 批量入库 → 通知 UI "导入完成"
```

### 进度状态

```dart
enum ImportStage {
  idle,
  parsing,      // 解析文件中
  aiProcessing, // AI 分类中
  saving,       // 入库中
  done,         // 完成
  error,        // 失败
}
```

### ImportResult 扩展

```dart
class ImportResult {
  final String source;
  final List<ParsedTransaction> transactions;
  final int aiClassifiedCount;  // AI 成功分类的数量
}
```

### settings_screen.dart 改动

文件选择器扩展：
```dart
allowedExtensions: ['csv', 'xlsx'],
```

提示文案更新：
```dart
subtitle: '支持微信、支付宝 CSV/Excel 文件',
```

---

## 影响范围

| 文件 | 操作 |
|------|------|
| `pubspec.yaml` | 添加 syncfusion_flutter_xlsio 依赖 |
| `lib/features/import/data/excel_parser.dart` | 新建 |
| `lib/features/import/data/ai_category_service.dart` | 新建 |
| `lib/features/import/data/import_repository.dart` | 修改（支持 Excel + AI 分类） |
| `lib/features/import/providers/import_providers.dart` | 修改（添加进度状态） |
| `lib/screens/settings/settings_screen.dart` | 修改（文件选择器 + 文案） |
