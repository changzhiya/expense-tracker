import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import 'ai_category_service.dart';
import 'ai_import_service.dart';
import 'csv_parser.dart';
import 'excel_parser.dart';
import 'text_extractor.dart';

class ImportRepository {
  final AppDatabase _db;
  final ApiClient _apiClient;

  ImportRepository(this._db, this._apiClient);

  /// 导入文件，支持 .csv 和 .xlsx 格式。
  ///
  /// 新流程：
  /// 1. TextExtractor.extract → 原始文本
  /// 2. AiImportService.processText → AI 处理（识别格式+提取字段+分类）
  /// 3. 失败 → 回退到 ExcelParser/CsvParser + AiCategoryService
  /// 4. insertTransactions → 入库
  ///
  /// [onBatchProgress] 批次进度回调
  Future<ImportResult> importFile(
    String filePath, {
    Function(int processed, int total)? onBatchProgress,
  }) async {
    ImportResult result;

    // 每次创建新的服务实例，确保使用最新的 API 配置
    final aiImportService = AiImportService(_apiClient);
    final aiCategoryService = AiCategoryService(_apiClient);

    try {
      // 阶段 1: 提取原始文本
      print('[ImportRepo] 阶段1: 提取文本 - $filePath');
      final rawText = await TextExtractor.extract(filePath);
      if (rawText.trim().isEmpty) {
        throw Exception('文件内容为空');
      }
      print('[ImportRepo] 文本提取成功，长度: ${rawText.length}');

      // 阶段 2: AI 全流程处理（格式识别 + 字段提取 + 分类）
      print('[ImportRepo] 阶段2: AI 处理');
      result = await aiImportService.processText(
        rawText,
        onBatchProgress: onBatchProgress,
      );
      print('[ImportRepo] AI 处理完成，交易数: ${result.transactions.length}');

      // AI 返回空结果，视为失败，走回退逻辑
      if (result.transactions.isEmpty) {
        print('[ImportRepo] AI 返回空结果，回退到传统解析');
        result = await _fallbackImport(filePath, onBatchProgress, aiCategoryService);
      }
    } catch (e) {
      // AI 处理失败，回退到传统解析 + AI 分类
      print('[ImportRepo] 阶段2失败: $e');
      result = await _fallbackImport(filePath, onBatchProgress, aiCategoryService);
    }

    // 阶段 3: 入库
    final rows = <Map<String, dynamic>>[];

    for (final t in result.transactions) {
      rows.add({
        'time': t.time.toIso8601String(),
        'amount': t.amount,
        'title': t.title,
        'category': t.category,
        'type': t.type,
        'source': t.source,
      });
    }

    await _db.insertTransactions(rows);

    return result;
  }

  /// 回退导入：使用 ExcelParser/CsvParser 解析 + AiCategoryService 分类。
  Future<ImportResult> _fallbackImport(
    String filePath,
    Function(int processed, int total)? onBatchProgress,
    AiCategoryService aiCategoryService,
  ) async {
    final ext = filePath.split('.').last.toLowerCase();
    print('[ImportRepo] 回退解析，文件类型: $ext');
    ImportResult result;

    if (ext == 'xls') {
      throw Exception('不支持旧版 .xls 格式，请在 Excel 中另存为 .xlsx 格式后重试');
    } else if (ext == 'xlsx') {
      result = await ExcelParser.parseFile(filePath);
    } else if (ext == 'csv') {
      result = await CsvParser.parseFile(filePath);
    } else {
      throw Exception('不支持的文件格式: .$ext');
    }
    print('[ImportRepo] 回退解析成功，交易数: ${result.transactions.length}');

    // 回退时仍尝试 AI 分类
    print('[ImportRepo] 尝试 AI 分类，交易数: ${result.transactions.length}');
    try {
      final categoryMap = await aiCategoryService.categorize(result.transactions);
      print('[ImportRepo] AI 分类完成，分类数: ${categoryMap?.length ?? 0}');

      // 重新构建交易列表，应用 AI 分类
      final classifiedTransactions = <ParsedTransaction>[];
      int aiClassifiedCount = 0;

      for (int i = 0; i < result.transactions.length; i++) {
        final t = result.transactions[i];
        final hasAiCategory = categoryMap != null && categoryMap.containsKey(i);
        final category = hasAiCategory
            ? categoryMap[i]!
            : (t.category.isNotEmpty ? t.category : AiCategoryService.fallbackCategory(t.title));

        if (hasAiCategory) {
          aiClassifiedCount++;
        }

        classifiedTransactions.add(ParsedTransaction(
          time: t.time,
          title: t.title,
          amount: t.amount,
          type: t.type,
          source: t.source,
          category: category,
        ));
      }

      print('[ImportRepo] AI 分类成功: $aiClassifiedCount/${result.transactions.length}');
      result = ImportResult(
        source: result.source,
        transactions: classifiedTransactions,
        aiClassifiedCount: aiClassifiedCount,
      );
    } catch (e) {
      print('[ImportRepo] AI 分类失败: $e');
      // AI 分类也失败，使用关键词回退分类
      final fallbackTransactions = result.transactions.map((t) {
        final category = t.category.isNotEmpty
            ? t.category
            : AiCategoryService.fallbackCategory(t.title);
        return ParsedTransaction(
          time: t.time,
          title: t.title,
          amount: t.amount,
          type: t.type,
          source: t.source,
          category: category,
        );
      }).toList();

      result = ImportResult(
        source: result.source,
        transactions: fallbackTransactions,
        aiClassifiedCount: 0,
      );
    }

    return result;
  }
}
