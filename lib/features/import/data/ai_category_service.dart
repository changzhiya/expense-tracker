import 'dart:convert';
import '../../../core/network/api_client.dart';
import 'csv_parser.dart';

class AiCategoryService {
  final ApiClient _apiClient;

  AiCategoryService(this._apiClient);

  /// 每批处理的最大条数
  static const int _batchSize = 60;

  /// 批量分类账单。返回 index → category 的映射。
  /// 如果 AI 未配置或调用失败，返回 null（调用方应回退到关键词匹配）。
  ///
  /// 自动分批处理（每批 60 条），避免 prompt 过长导致模型输出质量下降。
  Future<Map<int, String>?> categorize(List<ParsedTransaction> transactions) async {
    if (transactions.isEmpty) return {};

    final result = <int, String>{};

    // 分批处理
    for (var offset = 0; offset < transactions.length; offset += _batchSize) {
      final end = (offset + _batchSize).clamp(0, transactions.length);
      final batch = transactions.sublist(offset, end);

      // 构造当前批次的账单列表文本
      final buffer = StringBuffer();
      for (int i = 0; i < batch.length; i++) {
        buffer.writeln('$i. ${batch[i].title}');
      }

      final prompt = '''请为以下账单分类，返回 JSON 格式：
{"categories": [{"index": 0, "category": "分类名"}, ...]}

账单列表：
${buffer.toString()}
可选支出分类：餐饮美食、交通出行、休闲娱乐、日用百货、住房物业、转账红包、其他
可选收入分类：工资薪水、奖金、投资理财、兼职副业、红包、其他

分类规则：
- 含"转账"字眼 → 转账红包
- 含"先购后付" → 日用百货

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
        if (jsonContent == null) continue;

        final data = jsonDecode(jsonContent);
        final categories = data['categories'] as List?;
        if (categories == null) continue;

        // 将批次内的相对索引转换为全局索引
        for (final item in categories) {
          final localIndex = item['index'] as int?;
          final category = item['category'] as String?;
          if (localIndex != null && category != null) {
            result[offset + localIndex] = category;
          }
        }
      } catch (e) {
        // 单批失败，跳过继续下一批
        continue;
      }
    }

    return result.isEmpty ? null : result;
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
    // 收入分类（优先检查，避免被支出分类拦截）
    if (title.contains('工资') || title.contains('薪水')) {
      return '工资薪水';
    } else if (title.contains('奖金') || title.contains('年终奖')) {
      return '奖金';
    } else if (title.contains('分红') || title.contains('利息') || title.contains('理财') ||
               title.contains('收益')) {
      return '投资理财';
    } else if (title.contains('兼职') || title.contains('副业')) {
      return '兼职副业';
    } else if (title.contains('收') && title.contains('红包')) {
      return '红包';
    }
    // 支出分类
    else if (title.contains('餐') || title.contains('吃') || title.contains('食') ||
        title.contains('咖啡') || title.contains('奶茶') || title.contains('外卖') ||
        title.contains('火锅') || title.contains('烧烤')) {
      return '餐饮美食';
    } else if (title.contains('打车') || title.contains('交通') || title.contains('地铁') ||
               title.contains('公交') || title.contains('滴滴') || title.contains('加油') ||
               title.contains('停车') || title.contains('过路费')) {
      return '交通出行';
    } else if (title.contains('电影') || title.contains('游戏') || title.contains('KTV') ||
               title.contains('旅游') || title.contains('会员') || title.contains('订阅')) {
      return '休闲娱乐';
    } else if (title.contains('购物') || title.contains('超市') || title.contains('商场') ||
               title.contains('淘宝') || title.contains('京东') || title.contains('日用') ||
               title.contains('先购后付')) {
      return '日用百货';
    } else if (title.contains('住') || title.contains('房') || title.contains('租') ||
               title.contains('水电') || title.contains('物业') || title.contains('维修')) {
      return '住房物业';
    } else if (RegExp(r'转账').hasMatch(title) || title.contains('红包') ||
               title.contains('提现') || title.contains('还款')) {
      return '转账红包';
    }
    return '其他';
  }
}
