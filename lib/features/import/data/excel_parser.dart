import 'dart:io';
import 'package:excel/excel.dart';
import 'csv_parser.dart';

class ExcelParser {
  /// 解析 Excel (.xlsx) 文件，自动识别微信/支付宝格式。
  static Future<ImportResult> parseFile(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final excel = Excel.decodeBytes(bytes);

    if (excel.tables.isEmpty) {
      throw FormatException('Excel 文件为空');
    }

    // 读取第一个 sheet
    final sheet = excel.tables.values.first;
    final rows = <List<String>>[];

    for (int row = 0; row < sheet.maxRows; row++) {
      final rowData = <String>[];
      for (int col = 0; col < sheet.maxColumns; col++) {
        final cell = sheet.row(row)[col];
        rowData.add(cell?.value?.toString() ?? '');
      }
      rows.add(rowData);
    }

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
