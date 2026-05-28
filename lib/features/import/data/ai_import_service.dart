import 'dart:convert';

import '../../../core/network/api_client.dart';
import 'csv_parser.dart';

/// AI 导入服务：接收原始文本，分批发送给 AI 解析、分类。
///
/// 每批 80 条，AI 一次性完成格式识别 + 字段提取 + 分类。
/// 单批失败跳过，不影响其他批次。
class AiImportService {
  final ApiClient _apiClient;

  AiImportService(this._apiClient);

  /// 每批处理的最大行数
  static const int batchSize = 80;

  /// System Prompt
  static const _systemPrompt = '你是一个账单数据解析助手。你的任务是：\n'
      '1. 从原始文本中提取每一笔交易的字段\n'
      '2. 为每笔交易选择合适的分类\n'
      '只返回 JSON，不要其他文字。';

  // ──────────────────────────────────────────────
  // 公开接口
  // ──────────────────────────────────────────────

  /// 主入口：接收原始文本，返回解析 + 分类后的结果。
  ///
  /// [rawText] 由 TextExtractor 提取的原始文本。
  /// [onBatchProgress] 批次进度回调 (已处理条数, 总条数)。
  Future<ImportResult> processText(
    String rawText, {
    Function(int processed, int total)? onBatchProgress,
  }) async {
    // 1. 预处理：按行拆分，过滤空行
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.isEmpty) {
      print('[AiImportService] 文本为空，跳过');
      return ImportResult(source: 'unknown', transactions: []);
    }

    print('[AiImportService] 预处理完成，共 ${lines.length} 行');

    // 2. 用前 5 行识别来源格式
    final headerLines = lines.take(5).join('\n');
    final source = _detectSource(headerLines);
    print('[AiImportService] 识别来源: $source');

    // 3. 分批
    final batches = <List<String>>[];
    for (var i = 0; i < lines.length; i += batchSize) {
      final end = (i + batchSize).clamp(0, lines.length);
      batches.add(lines.sublist(i, end));
    }
    print('[AiImportService] 分成 ${batches.length} 批，每批最多 $batchSize 行');

    // 4. 逐批调用 AI
    final allTransactions = <ParsedTransaction>[];
    var processedCount = 0;

    for (final batch in batches) {
      try {
        final batchTransactions = await _processBatch(batch, source);
        allTransactions.addAll(batchTransactions);
      } catch (e) {
        // 单批失败，跳过并记录日志
        print('[AiImportService] 批次处理失败，跳过: $e');
      }

      processedCount += batch.length;
      onBatchProgress?.call(processedCount, lines.length);
    }

    return ImportResult(
      source: source,
      transactions: allTransactions,
      aiClassifiedCount: allTransactions.length,
    );
  }

  // ──────────────────────────────────────────────
  // 内部方法
  // ──────────────────────────────────────────────

  /// 通过关键词匹配识别账单来源（微信/支付宝/未知）
  String _detectSource(String headerText) {
    if (headerText.contains('微信') || headerText.contains('WeChat')) {
      return 'wechat';
    }
    if (headerText.contains('支付宝') || headerText.contains('Alipay')) {
      return 'alipay';
    }
    return 'unknown';
  }

  /// 构建用户 Prompt
  String _buildUserPrompt(List<String> batchLines, String source) {
    final sourceLabel = _sourceLabel(source);
    final textContent = batchLines.join('\n');

    return '请解析以下$sourceLabel账单原始文本，提取交易信息。\n'
        '\n'
        '【原始文本】\n'
        '$textContent\n'
        '\n'
        '【输出要求】\n'
        '返回严格的 JSON 格式：\n'
        '{"transactions": [{"time": "YYYY-MM-DD HH:mm:ss", "title": "简短描述", '
        '"amount": 25.50, "type": "expense", "category": "分类名"}]}\n'
        '\n'
        '【字段规则】\n'
        '- time: YYYY-MM-DD HH:mm:ss 格式\n'
        '- title: 不超过15个字\n'
        '- amount: 正数，不含货币符号\n'
        '- type: "expense"=支出, "income"=收入\n'
        '- category: 从以下选项选择\n'
        '\n'
        '【支出分类】餐饮美食、交通出行、休闲娱乐、日用百货、住房物业、转账红包、其他\n'
        '【收入分类】工资薪水、奖金、投资理财、兼职副业、红包、其他\n'
        '\n'
        '跳过空行、汇总行、非交易行。';
  }

  /// 来源显示名
  String _sourceLabel(String source) {
    switch (source) {
      case 'wechat':
        return '微信';
      case 'alipay':
        return '支付宝';
      default:
        return '账单';
    }
  }

  /// 发送一批文本到 AI，解析返回的 JSON
  Future<List<ParsedTransaction>> _processBatch(
    List<String> batchLines,
    String source,
  ) async {
    print('[AiImportService] 发送 ${batchLines.length} 行到 AI，来源: $source');

    try {
      final response = await _apiClient.chat(
        systemPrompt: _systemPrompt,
        messages: [
          ApiChatMessage(
            role: 'user',
            content: _buildUserPrompt(batchLines, source),
          ),
        ],
      );

      print('[AiImportService] AI 回复长度: ${response.reply.length}');

      // 从 reply 中提取 JSON
      final jsonMap = _extractJsonMap(response.reply);
      if (jsonMap == null) {
        print('[AiImportService] 无法解析 AI 返回的 JSON');
        print('[AiImportService] AI 原始回复: ${response.reply.substring(0, response.reply.length > 500 ? 500 : response.reply.length)}');
        return [];
      }

      final txList = jsonMap['transactions'];
      if (txList is! List) {
        print('[AiImportService] AI 返回中缺少 transactions 数组');
        print('[AiImportService] AI 返回的 JSON keys: ${jsonMap.keys.toList()}');
        return [];
      }

      print('[AiImportService] AI 返回 ${txList.length} 条交易');

      final transactions = txList
          .map((e) => _parseTransaction(e as Map<String, dynamic>, source))
          .whereType<ParsedTransaction>()
          .toList();

      print('[AiImportService] 解析成功 ${transactions.length} 条交易');
      return transactions;
    } catch (e) {
      print('[AiImportService] API 调用失败: $e');
      rethrow;
    }
  }

  /// 从 AI 回复文本中提取 JSON Map
  ///
  /// 支持：纯 JSON、markdown 代码块包裹的 JSON
  Map<String, dynamic>? _extractJsonMap(String text) {
    // 1. 尝试直接解析
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}

    // 2. 尝试从 ```json ... ``` 中提取
    final codeBlockMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(text);
    if (codeBlockMatch != null) {
      try {
        final decoded = jsonDecode(codeBlockMatch.group(1)!);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }

    // 3. 尝试从回复中找第一个 { ... } 块
    final braceMatch = RegExp(r'\{[\s\S]*\}').firstMatch(text);
    if (braceMatch != null) {
      try {
        final decoded = jsonDecode(braceMatch.group(0)!);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }

    return null;
  }

  /// 将 AI 返回的单条 JSON 对象解析为 ParsedTransaction
  ParsedTransaction? _parseTransaction(
    Map<String, dynamic> json,
    String source,
  ) {
    final timeStr = json['time'] as String?;
    final title = json['title'] as String? ?? '';
    final amount = (json['amount'] as num?)?.toDouble();
    final type = json['type'] as String?;
    final category = json['category'] as String? ?? '其他';

    if (timeStr == null || amount == null || amount <= 0) return null;

    final parsedType = (type == 'income') ? 'income' : 'expense';
    final txSource = 'import_${source == "unknown" ? "ai" : source}';

    // 解析时间字符串
    final time = DateTime.tryParse(timeStr);
    if (time == null) return null;

    return ParsedTransaction(
      time: time,
      title: title.length > 15 ? title.substring(0, 15) : title,
      amount: amount,
      type: parsedType,
      source: txSource,
      category: category,
    );
  }
}
