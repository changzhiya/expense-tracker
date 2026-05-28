# Excel 导入与 AI 自动分类实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 支持导入微信/支付宝 Excel (.xlsx) 账单，导入后 AI 自动分类记账。

**Architecture:** 新建 ExcelParser 解析 .xlsx 文件，新建 AiCategoryService 批量调用 AI 分类，扩展 ImportRepository 统一处理 CSV/Excel 导入流程，添加分阶段进度状态。

**Tech Stack:** Flutter, syncfusion_flutter_xlsio, http (OpenAI API), flutter_riverpod

---

## 文件结构

| 文件 | 操作 | 职责 |
|------|------|------|
| `pubspec.yaml` | 修改 | 添加 syncfusion_flutter_xlsio 依赖 |
| `lib/features/import/data/excel_parser.dart` | 新建 | 解析 .xlsx 文件为 ParsedTransaction 列表 |
| `lib/features/import/data/ai_category_service.dart` | 新建 | 批量调用 AI 对账单分类 |
| `lib/features/import/data/import_repository.dart` | 修改 | 统一 CSV/Excel 导入，集成 AI 分类 |
| `lib/features/import/providers/import_providers.dart` | 修改 | 添加分阶段进度状态 |
| `lib/screens/settings/settings_screen.dart` | 修改 | 文件选择器支持 .xlsx，文案更新 |

---

### Task 1: 添加依赖并创建 Excel 解析器

**Files:**
- Modify: `pubspec.yaml`
- Create: `lib/features/import/data/excel_parser.dart`

- [ ] **Step 1: 在 pubspec.yaml 中添加依赖**

在 `D:\codes\expense-tracker\pubspec.yaml` 的 `dependencies` 部分，在 `file_picker: ^6.1.0` 之后添加：

```yaml
  syncfusion_flutter_xlsio: ^28.0.0
```

- [ ] **Step 2: 运行 flutter pub get**

Run: `flutter pub get`
Expected: 依赖安装成功，无报错

- [ ] **Step 3: 创建 ExcelParser**

创建 `D:\codes\expense-tracker\lib\features\import\data\excel_parser.dart`：

```dart
import 'dart:io';
import 'package:syncfusion_flutter_xlsio/xlsio.dart';
import 'csv_parser.dart';

class ExcelParser {
  /// 解析 Excel (.xlsx) 文件，自动识别微信/支付宝格式。
  static Future<ImportResult> parseFile(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final Workbook workbook = await Workbook.openBytes(bytes);
    final Worksheet sheet = workbook.worksheets[0];

    // 读取所有行数据
    final rows = <List<String>>[];
    for (int row = 1; row <= sheet.getLastRow(); row++) {
      final rowData = <String>[];
      for (int col = 1; col <= sheet.getLastColumn(); col++) {
        final cell = sheet.getRowByIndex(row)![col - 1];
        rowData.add(cell?.computedValue?.toString() ?? '');
      }
      rows.add(rowData);
    }
    workbook.close();

    if (rows.isEmpty) {
      throw FormatException('Excel 文件为空');
    }

    // 识别格式：检查前几行是否有微信/支付宝关键词
    final headerText = rows.take(5).expand((r) => r).join(' ');

    if (headerText.contains('微信支付') || headerText.contains('交易时间')) {
      return _parseWechat(rows);
    } else if (headerText.contains('支付宝') || headerText.contains('交易号')) {
      return _parseAlipay(rows);
    } else {
      throw UnsupportedFileException('无法识别的 Excel 账单格式');
    }
  }

  /// 解析微信 Excel 账单。
  static ImportResult _parseWechat(List<List<String>> rows) {
    // 查找表头行（包含"交易时间"和"收/支"）
    int headerIndex = -1;
    for (int i = 0; i < rows.length; i++) {
      final rowText = rows[i].join(' ');
      if (rowText.contains('交易时间') && rowText.contains('收/支')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      throw FormatException('未找到微信账单表头');
    }

    final headers = rows[headerIndex].map((e) => e.trim()).toList();
    final transactions = <ParsedTransaction>[];

    for (int i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < headers.length) continue;

      final timeIndex = headers.indexWhere((h) => h.contains('交易时间'));
      final titleIndex = headers.indexWhere((h) => h == '商品');
      final amountIndex = headers.indexWhere((h) => h.contains('金额'));
      final typeIndex = headers.indexWhere((h) => h.contains('收/支'));

      if (timeIndex == -1 || amountIndex == -1) continue;

      final timeStr = row[timeIndex].trim();
      final title = titleIndex != -1 ? row[titleIndex].trim() : '微信消费';
      final amountStr = row[amountIndex].replaceAll('¥', '').trim();
      final type = typeIndex != -1 ? row[typeIndex].trim() : '支出';

      if (timeStr.isEmpty || amountStr.isEmpty) continue;

      final amount = double.tryParse(amountStr);
      if (amount == null) continue;

      final time = DateTime.tryParse(timeStr);
      if (time == null) continue;

      transactions.add(ParsedTransaction(
        time: time,
        title: title.isEmpty ? '微信消费' : title,
        amount: amount,
        type: type == '支出' ? 'expense' : 'income',
        source: 'import_wechat',
      ));
    }

    return ImportResult(source: 'wechat', transactions: transactions);
  }

  /// 解析支付宝 Excel 账单。
  static ImportResult _parseAlipay(List<List<String>> rows) {
    int headerIndex = -1;
    for (int i = 0; i < rows.length; i++) {
      final rowText = rows[i].join(' ');
      if (rowText.contains('交易创建时间') && rowText.contains('收/支')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      throw FormatException('未找到支付宝账单表头');
    }

    final headers = rows[headerIndex].map((e) => e.trim()).toList();
    final transactions = <ParsedTransaction>[];

    for (int i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < headers.length) continue;

      final timeIndex = headers.indexWhere((h) => h.contains('交易创建时间'));
      final titleIndex = headers.indexWhere((h) => h.contains('商品名称'));
      final amountIndex = headers.indexWhere((h) => h.contains('金额'));
      final typeIndex = headers.indexWhere((h) => h.contains('收/支'));

      if (timeIndex == -1 || amountIndex == -1) continue;

      final timeStr = row[timeIndex].trim();
      final title = titleIndex != -1 ? row[titleIndex].trim() : '支付宝消费';
      final amountStr = row[amountIndex]
          .replaceAll('¥', '')
          .replaceAll('元', '')
          .trim();
      final type = typeIndex != -1 ? row[typeIndex].trim() : '支出';

      if (timeStr.isEmpty || amountStr.isEmpty) continue;

      final amount = double.tryParse(amountStr);
      if (amount == null) continue;

      final time = DateTime.tryParse(timeStr);
      if (time == null) continue;

      transactions.add(ParsedTransaction(
        time: time,
        title: title.isEmpty ? '支付宝消费' : title,
        amount: amount,
        type: type == '支出' ? 'expense' : 'income',
        source: 'import_alipay',
      ));
    }

    return ImportResult(source: 'alipay', transactions: transactions);
  }
}
```

- [ ] **Step 4: 验证编译**

Run: `flutter analyze`
Expected: 无新增 error（可能有 pre-existing warnings）

- [ ] **Step 5: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/features/import/data/excel_parser.dart
git commit -m "feat(import): add Excel parser with WeChat/Alipay support"
```

---

### Task 2: 创建 AI 分类服务

**Files:**
- Create: `lib/features/import/data/ai_category_service.dart`

- [ ] **Step 1: 创建 AiCategoryService**

创建 `D:\codes\expense-tracker\lib\features\import\data\ai_category_service.dart`：

```dart
import 'dart:convert';
import '../../../core/network/api_client.dart';
import '../../../core/constants/categories.dart';
import 'csv_parser.dart';

class AiCategoryService {
  final ApiClient _apiClient;

  AiCategoryService(this._apiClient);

  /// 批量分类账单。返回 index → category 的映射。
  /// 如果 AI 未配置或调用失败，返回 null（调用方应回退到关键词匹配）。
  Future<Map<int, String>?> categorize(List<ParsedTransaction> transactions) async {
    if (transactions.isEmpty) return {};

    // 构造账单列表文本
    final buffer = StringBuffer();
    for (int i = 0; i < transactions.length; i++) {
      buffer.writeln('$i. ${transactions[i].title}');
    }

    final prompt = '''请为以下账单分类，返回 JSON 格式：
{"categories": [{"index": 0, "category": "分类名"}, ...]}

账单列表：
${buffer.toString()}
可选支出分类：餐饮美食、交通出行、休闲娱乐、日用百货、住房物业、转账红包、其他
可选收入分类：工资薪水、奖金、投资理财、兼职副业、红包、其他

注意：
1. 根据账单标题判断是支出还是收入，选择对应分类
2. 如果无法判断，默认归为"其他"
3. 只返回 JSON，不要其他文字''';

    try {
      final response = await _apiClient.chat(
        systemPrompt: '你是一个账单分类助手，只返回 JSON 格式的分类结果。',
        messages: [
          ApiChatMessage(role: 'user', content: prompt),
        ],
      );

      // 解析 AI 返回的 JSON
      final jsonContent = _extractJson(response.reply);
      if (jsonContent == null) return null;

      final data = jsonDecode(jsonContent);
      final categories = data['categories'] as List?;

      if (categories == null) return null;

      final result = <int, String>{};
      for (final item in categories) {
        final index = item['index'] as int?;
        final category = item['category'] as String?;
        if (index != null && category != null) {
          result[index] = category;
        }
      }

      return result;
    } catch (e) {
      // AI 调用失败，返回 null 让调用方回退
      return null;
    }
  }

  /// 从 AI 回复中提取 JSON。
  String? _extractJson(String content) {
    // 尝试直接解析
    try {
      jsonDecode(content);
      return content;
    } catch (_) {}

    // 尝试从 markdown 代码块中提取
    final jsonMatch = RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(content);
    if (jsonMatch != null) {
      return jsonMatch.group(1);
    }

    // 尝试找到 { ... } 部分
    final braceMatch = RegExp(r'\{[\s\S]*\}').firstMatch(content);
    if (braceMatch != null) {
      return braceMatch.group(0);
    }

    return null;
  }

  /// 关键词匹配回退（当 AI 不可用时使用）。
  static String fallbackCategory(String title) {
    if (title.contains('餐') || title.contains('吃') || title.contains('食') ||
        title.contains('咖啡') || title.contains('奶茶') || title.contains('外卖')) {
      return '餐饮美食';
    } else if (title.contains('打车') || title.contains('交通') || title.contains('地铁') ||
               title.contains('公交') || title.contains('滴滴') || title.contains('加油')) {
      return '交通出行';
    } else if (title.contains('电影') || title.contains('游戏') || title.contains('KTV') ||
               title.contains('旅游') || title.contains('会员')) {
      return '休闲娱乐';
    } else if (title.contains('购物') || title.contains('超市') || title.contains('商场') ||
               title.contains('淘宝') || title.contains('京东')) {
      return '日用百货';
    } else if (title.contains('住') || title.contains('房') || title.contains('租') ||
               title.contains('水电') || title.contains('物业')) {
      return '住房物业';
    } else if (title.contains('工资') || title.contains('薪水') || title.contains('奖金') ||
               title.contains('分红') || title.contains('利息')) {
      return '工资薪水';
    }
    return '其他';
  }
}
```

- [ ] **Step 2: 验证编译**

Run: `flutter analyze`
Expected: 无新增 error

- [ ] **Step 3: Commit**

```bash
git add lib/features/import/data/ai_category_service.dart
git commit -m "feat(import): add AI categorization service with batch prompt"
```

---

### Task 3: 更新 ImportRepository

**Files:**
- Modify: `lib/features/import/data/import_repository.dart`

- [ ] **Step 1: 替换 ImportRepository**

替换 `D:\codes\expense-tracker\lib\features\import\data\import_repository.dart` 的完整内容：

```dart
import 'dart:io';
import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../core/settings/settings_service.dart';
import 'csv_parser.dart';
import 'excel_parser.dart';
import 'ai_category_service.dart';

class ImportRepository {
  final AppDatabase _db;
  final ApiClient _apiClient;

  ImportRepository(this._db, this._apiClient);

  /// 导入文件，支持 .csv 和 .xlsx 格式。
  /// 返回 ImportResult，包含解析的账单和 AI 分类统计。
  Future<ImportResult> importFile(String filePath) async {
    // 根据扩展名选择解析器
    final ext = filePath.split('.').last.toLowerCase();
    final ImportResult result;

    if (ext == 'xlsx' || ext == 'xls') {
      result = await ExcelParser.parseFile(filePath);
    } else {
      result = await CsvParser.parseFile(filePath);
    }

    // 尝试 AI 分类
    final aiService = AiCategoryService(_apiClient);
    final categoryMap = await aiService.categorize(result.transactions);

    // 转换为数据库格式并插入
    final rows = <Map<String, dynamic>>[];
    int aiClassifiedCount = 0;

    for (int i = 0; i < result.transactions.length; i++) {
      final t = result.transactions[i];
      final category = categoryMap != null && categoryMap.containsKey(i)
          ? categoryMap[i]!
          : AiCategoryService.fallbackCategory(t.title);

      if (categoryMap != null && categoryMap.containsKey(i)) {
        aiClassifiedCount++;
      }

      rows.add({
        'time': t.time.toIso8601String(),
        'amount': t.amount,
        'title': t.title,
        'category': category,
        'type': t.type,
        'source': t.source,
      });
    }

    await _db.insertTransactions(rows);

    return ImportResult(
      source: result.source,
      transactions: result.transactions,
      aiClassifiedCount: aiClassifiedCount,
    );
  }
}
```

- [ ] **Step 2: 更新 ImportResult 添加 aiClassifiedCount**

在 `D:\codes\expense-tracker\lib\features\import\data\csv_parser.dart` 中，修改 `ImportResult` 类：

```dart
class ImportResult {
  final String source;
  final List<ParsedTransaction> transactions;
  final int aiClassifiedCount;

  ImportResult({
    required this.source,
    required this.transactions,
    this.aiClassifiedCount = 0,
  });
}
```

- [ ] **Step 3: 验证编译**

Run: `flutter analyze`
Expected: 无新增 error

- [ ] **Step 4: Commit**

```bash
git add lib/features/import/data/import_repository.dart lib/features/import/data/csv_parser.dart
git commit -m "feat(import): integrate AI categorization into import flow"
```

---

### Task 4: 更新 ImportNotifier 添加进度状态

**Files:**
- Modify: `lib/features/import/providers/import_providers.dart`

- [ ] **Step 1: 替换 import_providers.dart**

替换 `D:\codes\expense-tracker\lib\features\import\providers\import_providers.dart` 的完整内容：

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import '../../../screens/settings/ai_config_screen.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../data/import_repository.dart';

final importRepositoryProvider = Provider<ImportRepository>((ref) {
  return ImportRepository(
    ref.watch(databaseProvider),
    ref.watch(apiClientProvider), // apiClientProvider 来自 chat_providers.dart
  );
});

final importProvider =
    StateNotifierProvider<ImportNotifier, ImportState>((ref) {
  return ImportNotifier(ref.watch(importRepositoryProvider));
});

/// 导入阶段
enum ImportStage {
  idle,
  parsing,
  aiProcessing,
  saving,
  done,
  error,
}

/// 导入状态
class ImportState {
  final ImportStage stage;
  final String? errorMessage;
  final int? totalCount;
  final int? aiClassifiedCount;

  const ImportState({
    this.stage = ImportStage.idle,
    this.errorMessage,
    this.totalCount,
    this.aiClassifiedCount,
  });
}

class ImportNotifier extends StateNotifier<ImportState> {
  final ImportRepository _repository;

  ImportNotifier(this._repository) : super(const ImportState());

  Future<void> importFile(String filePath) async {
    // 阶段 1: 解析文件
    state = const ImportState(stage: ImportStage.parsing);

    try {
      // 阶段 2: AI 分类 + 入库（在 repository 内部完成）
      state = const ImportState(stage: ImportStage.aiProcessing);

      final result = await _repository.importFile(filePath);

      // 阶段 3: 完成
      state = ImportState(
        stage: ImportStage.done,
        totalCount: result.transactions.length,
        aiClassifiedCount: result.aiClassifiedCount,
      );

      // 刷新交易列表
      // 注意：这里需要通过 ref 但 StateNotifier 无法直接访问
      // 由 UI 层在监听到 done 状态后手动刷新
    } catch (e) {
      state = ImportState(
        stage: ImportStage.error,
        errorMessage: e.toString(),
      );
    }
  }

  void reset() {
    state = const ImportState();
  }
}
```

- [ ] **Step 2: 验证编译**

Run: `flutter analyze`
Expected: 无新增 error

- [ ] **Step 3: Commit**

```bash
git add lib/features/import/providers/import_providers.dart
git commit -m "feat(import): add staged progress state for import flow"
```

---

### Task 5: 更新设置页面 UI

**Files:**
- Modify: `lib/screens/settings/settings_screen.dart`

- [ ] **Step 1: 更新 settings_screen.dart**

在 `D:\codes\expense-tracker\lib\screens\settings\settings_screen.dart` 中：

1. 修改导入按钮文案（约第 43 行）：
```dart
subtitle: '支持微信、支付宝 CSV/Excel 文件',
```

2. 修改 `_importFile` 方法（约第 98-123 行）：

```dart
  Future<void> _importFile(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls'],
    );

    if (result != null && result.files.single.path != null) {
      final filePath = result.files.single.path!;

      // 显示导入中提示
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('正在导入账单...'),
            duration: Duration(seconds: 3),
          ),
        );
      }

      await ref.read(importProvider.notifier).importFile(filePath);

      final state = ref.read(importProvider);

      if (context.mounted) {
        // 先清除之前的 SnackBar
        ScaffoldMessenger.of(context).clearSnackBars();

        if (state.stage == ImportStage.done) {
          final msg = state.aiClassifiedCount != null && state.aiClassifiedCount! > 0
              ? '导入成功：${state.totalCount} 条账单（AI 分类 ${state.aiClassifiedCount} 条）'
              : '导入成功：${state.totalCount} 条账单';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
          // 刷新交易列表
          ref.invalidate(todayTransactionsProvider);
          ref.invalidate(monthlyTransactionsProvider);
          ref.invalidate(monthlyStatsProvider);
          ref.invalidate(weekStatsProvider);
        } else if (state.stage == ImportStage.error) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('导入失败：${state.errorMessage}')),
          );
        }

        // 重置状态
        ref.read(importProvider.notifier).reset();
      }
    }
  }
```

- [ ] **Step 2: 验证编译**

Run: `flutter analyze`
Expected: 无新增 error

- [ ] **Step 3: Commit**

```bash
git add lib/screens/settings/settings_screen.dart
git commit -m "feat(import): update settings UI for Excel support and progress"
```

---

### Task 6: 最终验证

- [ ] **Step 1: 全量编译验证**

Run: `flutter build windows --debug`
Expected: 构建成功

- [ ] **Step 2: 功能测试清单**

Run: `flutter run -d windows`

测试清单：
1. **Excel 导入**：选择 .xlsx 文件 → 验证解析成功 → 验证账单入库
2. **CSV 导入**：选择 .csv 文件 → 验证原有功能不受影响
3. **AI 分类**：配置 API Key 后导入 → 验证 AI 分类结果 → 验证分类准确度
4. **无 AI 回退**：不配置 API Key 导入 → 验证关键词匹配回退正常
5. **进度显示**：导入过程中观察 SnackBar 提示
6. **错误处理**：选择非账单 Excel 文件 → 验证错误提示

- [ ] **Step 3: Commit（如有修复）**

```bash
git add -A
git commit -m "fix: resolve issues found during Excel import verification"
```
