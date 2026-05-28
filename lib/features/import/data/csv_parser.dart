import 'dart:io';
import 'package:csv/csv.dart';
import 'package:charset_converter/charset_converter.dart';

class CsvParser {
  // 自动识别文件来源并解析
  static Future<ImportResult> parseFile(String filePath) async {
    final bytes = await File(filePath).readAsBytes();

    // 尝试 GBK 解码（支付宝 CSV）
    String content;
    try {
      content = await CharsetConverter.decode("gbk", bytes);
    } catch (e) {
      // 回退到 UTF-8
      content = String.fromCharCodes(bytes);
    }

    // 根据表头识别来源
    if (content.contains('微信支付') || content.contains('交易时间')) {
      return _parseWechat(content);
    } else if (content.contains('支付宝') || content.contains('交易号')) {
      return _parseAlipay(content);
    } else {
      throw UnsupportedFileException(
        '无法识别的 CSV 账单格式。'
        '请确认文件是微信或支付宝导出的账单。\n'
        '文件前200字符: ${content.substring(0, content.length > 200 ? 200 : content.length)}',
      );
    }
  }

  // 解析微信账单
  static ImportResult _parseWechat(String content) {
    final lines = const CsvToListConverter().convert(content);

    // 查找表头行
    int headerIndex = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].contains('交易时间') && lines[i].contains('收/支')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      throw FormatException('未找到表头');
    }

    final headers = lines[headerIndex].map((e) => e.toString().trim()).toList();
    final transactions = <ParsedTransaction>[];

    for (int i = headerIndex + 1; i < lines.length; i++) {
      final row = lines[i];
      if (row.length < headers.length) continue;

      final timeStr = row[headers.indexOf('交易时间')].toString().trim();
      final title = row[headers.indexOf('商品')].toString().trim();
      final amountStr = row[headers.indexOf('金额(元)')].toString().replaceAll('¥', '').trim();
      final type = row[headers.indexOf('收/支')].toString().trim();

      if (timeStr.isEmpty || amountStr.isEmpty) continue;

      final amount = double.tryParse(amountStr);
      if (amount == null) continue;

      transactions.add(ParsedTransaction(
        time: DateTime.parse(timeStr),
        title: title.isEmpty ? '微信消费' : title,
        amount: amount,
        type: type == '支出' ? 'expense' : 'income',
        source: 'import_wechat',
      ));
    }

    return ImportResult(
      source: 'wechat',
      transactions: transactions,
    );
  }

  // 解析支付宝账单
  static ImportResult _parseAlipay(String content) {
    final lines = const CsvToListConverter().convert(content);

    int headerIndex = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].toString().contains('交易创建时间') && lines[i].toString().contains('收/支')) {
        headerIndex = i;
        break;
      }
    }

    if (headerIndex == -1) {
      throw FormatException('未找到表头');
    }

    final headers = lines[headerIndex].map((e) => e.toString().trim()).toList();
    final transactions = <ParsedTransaction>[];

    for (int i = headerIndex + 1; i < lines.length; i++) {
      final row = lines[i];
      if (row.length < headers.length) continue;

      final timeIndex = headers.indexWhere((h) => h.contains('交易创建时间'));
      final titleIndex = headers.indexWhere((h) => h.contains('商品名称'));
      final amountIndex = headers.indexWhere((h) => h.contains('金额'));
      final typeIndex = headers.indexWhere((h) => h.contains('收/支'));

      if (timeIndex == -1 || amountIndex == -1) continue;

      final timeStr = row[timeIndex].toString().trim();
      final title = titleIndex != -1 ? row[titleIndex].toString().trim() : '支付宝消费';
      final amountStr = row[amountIndex].toString().replaceAll('¥', '').replaceAll('元', '').trim();
      final type = typeIndex != -1 ? row[typeIndex].toString().trim() : '支出';

      if (timeStr.isEmpty || amountStr.isEmpty) continue;

      final amount = double.tryParse(amountStr);
      if (amount == null) continue;

      transactions.add(ParsedTransaction(
        time: DateTime.parse(timeStr),
        title: title.isEmpty ? '支付宝消费' : title,
        amount: amount,
        type: type == '支出' ? 'expense' : 'income',
        source: 'import_alipay',
      ));
    }

    return ImportResult(
      source: 'alipay',
      transactions: transactions,
    );
  }
}

class ParsedTransaction {
  final DateTime time;
  final String title;
  final double amount;
  final String type;
  final String source;
  final String category;

  ParsedTransaction({
    required this.time,
    required this.title,
    required this.amount,
    required this.type,
    required this.source,
    this.category = '其他',
  });
}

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

class UnsupportedFileException implements Exception {
  final String message;
  UnsupportedFileException(this.message);

  @override
  String toString() => 'UnsupportedFileException: $message';
}
