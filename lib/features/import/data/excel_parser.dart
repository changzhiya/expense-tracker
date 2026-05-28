import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import 'csv_parser.dart';

class ExcelParser {
  /// xlsx XML 命名空间。
  static const _ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';

  /// 解析 Excel (.xlsx) 文件，自动识别微信/支付宝格式。
  static Future<ImportResult> parseFile(String filePath) async {
    final bytes = await File(filePath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    // 读取共享字符串表
    final sharedStrings = _readSharedStrings(archive);

    // 读取第一个工作表
    final sheetData = _readSheet(archive, sharedStrings);

    if (sheetData.isEmpty) {
      throw FormatException('Excel 文件为空');
    }

    // 识别格式：检查前几行是否有微信/支付宝关键词
    final headerText = sheetData.take(5).expand((r) => r).join(' ');

    // 诊断：输出解析结果帮助调试
    final diagnostic = StringBuffer();
    diagnostic.writeln('=== Excel Parse Diagnostic ===');
    diagnostic.writeln('Shared strings count: ${sharedStrings.length}');
    diagnostic.writeln('Sheet row count: ${sheetData.length}');
    diagnostic.writeln('First 5 rows:');
    for (int i = 0; i < sheetData.length && i < 5; i++) {
      diagnostic.writeln('  Row $i: ${sheetData[i]}');
    }
    diagnostic.writeln('Header text: ${headerText.substring(0, headerText.length > 200 ? 200 : headerText.length)}');

    if (headerText.contains('微信支付') || headerText.contains('交易时间')) {
      return _parseWechat(sheetData);
    } else if (headerText.contains('支付宝') || headerText.contains('交易号')) {
      return _parseAlipay(sheetData);
    } else {
      throw UnsupportedFileException(
        '无法识别的 Excel 账单格式。'
        '请确认文件是微信或支付宝导出的账单。\n'
        '诊断信息:\n${diagnostic.toString()}',
      );
    }
  }

  /// 读取共享字符串表。
  static List<String> _readSharedStrings(Archive archive) {
    final file = archive.findFile('xl/sharedStrings.xml');
    if (file == null) return [];

    final content = utf8.decode(file.content as List<int>);
    final doc = XmlDocument.parse(content);
    final strings = <String>[];

    // 使用命名空间查找 si 元素
    for (final si in doc.findAllElements('si', namespace: _ns)) {
      // 处理富文本（<r><t>）和普通文本（<t>）
      final textParts = <String>[];
      for (final t in si.findAllElements('t', namespace: _ns)) {
        textParts.add(t.innerText);
      }
      strings.add(textParts.join());
    }

    return strings;
  }

  /// 读取第一个工作表数据。
  static List<List<String>> _readSheet(Archive archive, List<String> sharedStrings) {
    final sheetFile = archive.findFile('xl/worksheets/sheet1.xml');
    if (sheetFile == null) {
      throw FormatException('未找到工作表');
    }

    final content = utf8.decode(sheetFile.content as List<int>);
    final doc = XmlDocument.parse(content);
    final rows = <List<String>>[];

    // 查找所有 row 元素
    for (final row in doc.findAllElements('row', namespace: _ns)) {
      final rowData = <String>[];

      // 查找所有 c（单元格）元素
      for (final cell in row.findAllElements('c', namespace: _ns)) {
        final cellType = cell.getAttribute('t') ?? '';
        final vElements = cell.findAllElements('v', namespace: _ns);
        final value = vElements.isNotEmpty ? vElements.first.innerText : '';

        if (cellType == 's') {
          // 共享字符串
          final index = int.tryParse(value) ?? -1;
          if (index >= 0 && index < sharedStrings.length) {
            rowData.add(sharedStrings[index]);
          } else {
            rowData.add('');
          }
        } else if (cellType == 'b') {
          rowData.add(value == '1' ? 'TRUE' : 'FALSE');
        } else if (cellType == 'inlineStr') {
          final isElements = cell.findAllElements('is', namespace: _ns);
          if (isElements.isNotEmpty) {
            final tElements = isElements.first.findAllElements('t', namespace: _ns);
            rowData.add(tElements.isNotEmpty ? tElements.first.innerText : '');
          } else {
            rowData.add('');
          }
        } else {
          rowData.add(value);
        }
      }

      if (rowData.isNotEmpty) {
        rows.add(rowData);
      }
    }

    return rows;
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

    print('[ExcelParser] 微信表头行: $headerIndex');
    final headers = rows[headerIndex].map((e) => e.trim()).toList();
    print('[ExcelParser] 表头: $headers');
    print('[ExcelParser] 数据行数: ${rows.length - headerIndex - 1}');
    final transactions = <ParsedTransaction>[];

    for (int i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < headers.length) {
        if (i <= headerIndex + 3) print('[ExcelParser] 跳过行$i: 列数不足 (${row.length} < ${headers.length})');
        continue;
      }

      final timeIndex = headers.indexWhere((h) => h.contains('交易时间'));
      final titleIndex = headers.indexWhere((h) => h == '商品');
      final amountIndex = headers.indexWhere((h) => h.contains('金额'));
      final typeIndex = headers.indexWhere((h) => h.contains('收/支'));

      if (timeIndex == -1 || amountIndex == -1) {
        if (i <= headerIndex + 3) print('[ExcelParser] 跳过行$i: 找不到时间或金额列 (timeIndex=$timeIndex, amountIndex=$amountIndex)');
        continue;
      }

      final timeStr = row[timeIndex].trim();
      final title = titleIndex != -1 ? row[titleIndex].trim() : '微信消费';
      final amountStr = row[amountIndex].replaceAll('¥', '').trim();
      final type = typeIndex != -1 ? row[typeIndex].trim() : '支出';

      if (timeStr.isEmpty || amountStr.isEmpty) {
        if (i <= headerIndex + 3) print('[ExcelParser] 跳过行$i: 时间或金额为空 (time="$timeStr", amount="$amountStr")');
        continue;
      }

      final amount = _parseAmount(amountStr);
      if (amount == null) {
        if (i <= headerIndex + 3) print('[ExcelParser] 跳过行$i: 金额解析失败 ("$amountStr")');
        continue;
      }

      final time = _parseDateTime(timeStr);
      if (time == null) {
        if (i <= headerIndex + 3) print('[ExcelParser] 跳过行$i: 时间解析失败 ("$timeStr")');
        continue;
      }

      transactions.add(ParsedTransaction(
        time: time,
        title: title.isEmpty ? '微信消费' : title,
        amount: amount,
        type: type == '支出' ? 'expense' : 'income',
        source: 'import_wechat',
      ));
    }

    print('[ExcelParser] 解析完成，交易数: ${transactions.length}');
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
          .replaceAll(',', '')
          .trim();
      final type = typeIndex != -1 ? row[typeIndex].trim() : '支出';

      if (timeStr.isEmpty || amountStr.isEmpty) continue;

      final amount = _parseAmount(amountStr);
      if (amount == null) continue;

      final time = _parseDateTime(timeStr);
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

  /// 解析金额字符串，支持千位分隔符。
  static double? _parseAmount(String amountStr) {
    final cleaned = amountStr.replaceAll(',', '').replaceAll('¥', '').replaceAll('元', '').trim();
    return double.tryParse(cleaned);
  }

  /// 解析多种格式的日期时间字符串，支持 Excel 序列号。
  static DateTime? _parseDateTime(String timeStr) {
    // 1. 尝试解析为 Excel 序列号（如 "46170.3542361111"）
    final serialNum = double.tryParse(timeStr);
    if (serialNum != null && serialNum > 40000 && serialNum < 60000) {
      return _excelSerialToDateTime(serialNum);
    }

    // 2. 标准 ISO 格式
    final standard = DateTime.tryParse(timeStr);
    if (standard != null) return standard;

    // 3. 斜杠格式: 2026/05/28 11:16:15
    final slashMatch = RegExp(r'(\d{4})/(\d{1,2})/(\d{1,2})\s+(\d{1,2}):(\d{1,2}):(\d{1,2})').firstMatch(timeStr);
    if (slashMatch != null) {
      return DateTime(
        int.parse(slashMatch.group(1)!),
        int.parse(slashMatch.group(2)!),
        int.parse(slashMatch.group(3)!),
        int.parse(slashMatch.group(4)!),
        int.parse(slashMatch.group(5)!),
        int.parse(slashMatch.group(6)!),
      );
    }

    // 4. 中文格式: 2026年05月28日 11:16:15
    final chineseMatch = RegExp(r'(\d{4})年(\d{1,2})月(\d{1,2})日\s+(\d{1,2}):(\d{1,2}):(\d{1,2})').firstMatch(timeStr);
    if (chineseMatch != null) {
      return DateTime(
        int.parse(chineseMatch.group(1)!),
        int.parse(chineseMatch.group(2)!),
        int.parse(chineseMatch.group(3)!),
        int.parse(chineseMatch.group(4)!),
        int.parse(chineseMatch.group(5)!),
        int.parse(chineseMatch.group(6)!),
      );
    }

    // 5. 纯日期: 2026-05-28
    final dateOnlyMatch = RegExp(r'(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(timeStr);
    if (dateOnlyMatch != null) {
      return DateTime(
        int.parse(dateOnlyMatch.group(1)!),
        int.parse(dateOnlyMatch.group(2)!),
        int.parse(dateOnlyMatch.group(3)!),
      );
    }

    return null;
  }

  /// 将 Excel 日期序列号转换为 DateTime。
  ///
  /// Excel 以 1900-01-01 为基数（序列号 1），但有一个历史 bug：
  /// 将 1900 年视为闰年，所以 1900-03-01 之后的日期需要减 1。
  static DateTime _excelSerialToDateTime(double serial) {
    // Excel 基准日期 1900-01-01，序列号 1
    final excelEpoch = DateTime(1899, 12, 31);
    final days = serial.toInt();
    final dayFraction = serial - days;

    var date = excelEpoch.add(Duration(days: days));

    // 修正 Excel 的 1900 闰年 bug（序列号 > 59 的日期多算了一天）
    if (serial > 59) {
      date = date.subtract(const Duration(days: 1));
    }

    // 还原一天中的时间部分
    final totalSeconds = (dayFraction * 86400).round();
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    return DateTime(date.year, date.month, date.day, hours, minutes, seconds);
  }
}
