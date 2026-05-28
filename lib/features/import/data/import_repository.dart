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
