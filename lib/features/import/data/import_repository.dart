import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import 'ai_category_service.dart';
import 'csv_parser.dart';
import 'excel_parser.dart';

/// 导入阶段
enum ImportStage {
  idle,
  parsing,
  aiProcessing,
  saving,
  done,
  error,
}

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
    Function(ImportStage stage, String message)? onProgress,
  }) async {
    ImportResult result;

    // 阶段 1: 解析文件
    onProgress?.call(ImportStage.parsing, '正在解析文件...');
    final ext = filePath.split('.').last.toLowerCase();
    print('[ImportRepo] 解析文件，类型: $ext');

    if (ext == 'xls') {
      throw Exception('不支持旧版 .xls 格式，请在 Excel 中另存为 .xlsx 格式后重试');
    } else if (ext == 'xlsx') {
      result = await ExcelParser.parseFile(filePath);
    } else if (ext == 'csv') {
      result = await CsvParser.parseFile(filePath);
    } else {
      throw Exception('不支持的文件格式: .$ext');
    }
    print('[ImportRepo] 解析成功，交易数: ${result.transactions.length}');

    if (result.transactions.isEmpty) {
      throw Exception('未解析到有效交易记录');
    }

    // 阶段 2: AI 分类（可选，失败不影响导入）
    onProgress?.call(ImportStage.aiProcessing, 'AI 智能分类中...');
    final aiCategoryService = AiCategoryService(_apiClient);
    try {
      print('[ImportRepo] AI 分类，交易数: ${result.transactions.length}');
      final categoryMap = await aiCategoryService.categorize(result.transactions);
      print('[ImportRepo] AI 分类完成，分类数: ${categoryMap?.length ?? 0}');

      if (categoryMap != null && categoryMap.isNotEmpty) {
        final classified = <ParsedTransaction>[];
        int aiCount = 0;
        for (int i = 0; i < result.transactions.length; i++) {
          final t = result.transactions[i];
          final hasAi = categoryMap.containsKey(i);
          final category = hasAi
              ? categoryMap[i]!
              : (t.category.isNotEmpty ? t.category : AiCategoryService.fallbackCategory(t.title));
          if (hasAi) aiCount++;
          classified.add(ParsedTransaction(
            time: t.time, title: t.title, amount: t.amount,
            type: t.type, source: t.source, category: category,
          ));
        }
        result = ImportResult(
          source: result.source, transactions: classified, aiClassifiedCount: aiCount,
        );
      }
    } catch (e) {
      print('[ImportRepo] AI 分类失败，使用关键词回退: $e');
      final fallback = result.transactions.map((t) {
        final category = t.category.isNotEmpty
            ? t.category
            : AiCategoryService.fallbackCategory(t.title);
        return ParsedTransaction(
          time: t.time, title: t.title, amount: t.amount,
          type: t.type, source: t.source, category: category,
        );
      }).toList();
      result = ImportResult(source: result.source, transactions: fallback, aiClassifiedCount: 0);
    }

    // 阶段 3: 入库
    onProgress?.call(ImportStage.saving, '正在保存...');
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
    print('[ImportRepo] 入库完成，共 ${rows.length} 条');

    return result;
  }
}
