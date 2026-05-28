import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:charset_converter/charset_converter.dart';
import 'package:xml/xml.dart';

/// 纯文本提取器，负责从 xlsx/csv 文件中提取原始文本。
///
/// 不包含任何格式识别逻辑，只输出原始文本行，
/// 供后续 AI 处理识别格式和提取字段。
class TextExtractor {
  /// xlsx XML 命名空间
  static const _ns = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';

  /// 从 xlsx 文件提取纯文本内容。
  ///
  /// 解压 ZIP -> 读取 sharedStrings.xml 和 sheet1.xml ->
  /// 将每个单元格的值拼接为 tab 分隔的行文本。
  static Future<String> extractFromXlsx(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('文件不存在', filePath);
    }
    final bytes = await file.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    final sharedStrings = _readSharedStrings(archive);
    final sheetData = _readSheet(archive, sharedStrings);

    if (sheetData.isEmpty) {
      return '';
    }

    final buffer = StringBuffer();
    for (final row in sheetData) {
      buffer.writeln(row.join('\t'));
    }
    return buffer.toString();
  }

  /// 从 csv 文件提取纯文本内容。
  ///
  /// 先尝试 GBK 解码（支付宝 CSV 常用），失败则回退到 UTF-8。
  static Future<String> extractFromCsv(String filePath) async {
    final bytes = await File(filePath).readAsBytes();

    try {
      return await CharsetConverter.decode('gbk', bytes);
    } catch (e) {
      return String.fromCharCodes(bytes);
    }
  }

  /// 根据文件扩展名自动选择提取方式。
  static Future<String> extract(String filePath) async {
    final ext = filePath.split('.').last.toLowerCase();
    switch (ext) {
      case 'xlsx':
        return extractFromXlsx(filePath);
      case 'xls':
        throw UnsupportedError('不支持旧版 .xls 格式，请转换为 .xlsx');
      case 'csv':
        return extractFromCsv(filePath);
      default:
        throw UnsupportedError('不支持的文件格式: $ext');
    }
  }

  // ──────────────────────────────────────────────
  // xlsx 内部解析方法（复用 ExcelParser 逻辑）
  // ──────────────────────────────────────────────

  /// 读取共享字符串表
  static List<String> _readSharedStrings(Archive archive) {
    final file = archive.findFile('xl/sharedStrings.xml');
    if (file == null) return [];

    final content = utf8.decode(file.content as List<int>);
    final doc = XmlDocument.parse(content);
    final strings = <String>[];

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

  /// 读取第一个工作表数据，返回原始文本行
  static List<List<String>> _readSheet(
    Archive archive,
    List<String> sharedStrings,
  ) {
    final sheetFile = archive.findFile('xl/worksheets/sheet1.xml');
    if (sheetFile == null) {
      throw const FormatException('未找到工作表');
    }

    final content = utf8.decode(sheetFile.content as List<int>);
    final doc = XmlDocument.parse(content);
    final rows = <List<String>>[];

    for (final row in doc.findAllElements('row', namespace: _ns)) {
      final rowData = <String>[];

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
            final tElements =
                isElements.first.findAllElements('t', namespace: _ns);
            rowData.add(
                tElements.isNotEmpty ? tElements.first.innerText : '');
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
}
