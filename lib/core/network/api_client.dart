import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiClient {
  final http.Client _client;
  final String _baseUrl;
  final String _apiKey;
  final String _model;

  ApiClient({
    required String baseUrl,
    required String apiKey,
    required String model,
  })  : _client = http.Client(),
        _baseUrl = baseUrl,
        _apiKey = apiKey,
        _model = model;

  /// 获取可用模型列表（静态方法，用于设置页面）
  static Future<List<String>> fetchModels({
    required String baseUrl,
    required String apiKey,
  }) async {
    if (apiKey.isEmpty) throw Exception('API Key 未配置');
    if (baseUrl.isEmpty) throw Exception('API 地址未配置');

    // 尝试多种常见的模型列表端点
    final endpoints = ['$baseUrl/models', baseUrl.replaceAll('/v1', '/v1/models')];

    http.Response? lastResponse;
    for (final url in endpoints) {
      try {
        final response = await http.get(
          Uri.parse(url),
          headers: {
            'Authorization': 'Bearer $apiKey',
          },
        ).timeout(const Duration(seconds: 15));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          // OpenAI 格式: {"data": [{"id": "model-name", ...}, ...]}
          if (data is Map<String, dynamic> && data.containsKey('data')) {
            final models = (data['data'] as List)
                .map((m) => m['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList()
              ..sort();
            return models;
          }
          // 某些 API 返回直接是数组
          if (data is List) {
            return data
                .map((m) => m is Map ? (m['id']?.toString() ?? '') : m.toString())
                .where((id) => id.isNotEmpty)
                .toList()
              ..sort();
          }
        }
        lastResponse = response;
      } catch (e) {
        continue;
      }
    }

    // 所有端点都失败
    if (lastResponse != null) {
      throw Exception('获取模型列表失败 (${lastResponse.statusCode})');
    }
    throw Exception('无法连接到服务器');
  }

  /// Send a chat completion request and parse the structured JSON reply.
  Future<ChatResponse> chat({
    required String systemPrompt,
    required List<ApiChatMessage> messages,
  }) async {
    if (_apiKey.isEmpty) {
      throw Exception('API Key 未配置，请在「我的 → AI 配置」中设置');
    }

    if (_baseUrl.isEmpty) {
      throw Exception('API 地址未配置');
    }

    try {
      final url = '$_baseUrl/chat/completions';

      final response = await _client.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            ...messages.map((m) => {'role': m.role, 'content': m.content}),
          ],
          'temperature': 0.7,
        }),
      ).timeout(const Duration(seconds: 120));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];

        // 尝试解析为 ChatResponse JSON（含 reply/is_tracking/bill_data 字段）
        try {
          final jsonContent = jsonDecode(content);
          if (jsonContent is Map<String, dynamic> && jsonContent.containsKey('reply')) {
            return ChatResponse.fromJson(jsonContent);
          }
        } catch (_) {}

        // 尝试从 markdown 代码块中提取 ChatResponse JSON
        final jsonMatch = RegExp(r'```json\s*([\s\S]*?)\s*```').firstMatch(content);
        if (jsonMatch != null) {
          try {
            final jsonContent = jsonDecode(jsonMatch.group(1)!);
            if (jsonContent is Map<String, dynamic> && jsonContent.containsKey('reply')) {
              return ChatResponse.fromJson(jsonContent);
            }
          } catch (_) {}
        }

        // 其他所有情况，作为普通文本回复（AI 分类、闲聊等）
        return ChatResponse(
          reply: content,
          isTracking: false,
        );
      } else {
        throw Exception('API 请求失败 (${response.statusCode})');
      }
    } catch (e) {
      rethrow;
    }
  }
}

// ---------------------------------------------------------------------------
// Message / Response models used only at the API layer.
// ---------------------------------------------------------------------------

class ApiChatMessage {
  final String role;
  final String content;

  const ApiChatMessage({required this.role, required this.content});
}

class ChatResponse {
  final String reply;
  final bool isTracking;
  final BillData? billData;

  const ChatResponse({
    required this.reply,
    required this.isTracking,
    this.billData,
  });

  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    return ChatResponse(
      reply: json['reply'] ?? '',
      isTracking: json['is_tracking'] ?? false,
      billData: json['bill_data'] != null
          ? BillData.fromJson(json['bill_data'] as Map<String, dynamic>)
          : null,
    );
  }
}

class BillData {
  final double amount;
  final String type;
  final String category;
  final String title;

  const BillData({
    required this.amount,
    required this.type,
    required this.category,
    required this.title,
  });

  factory BillData.fromJson(Map<String, dynamic> json) {
    return BillData(
      amount: (json['amount'] as num).toDouble(),
      type: json['type'] ?? '支出',
      category: json['category'] ?? '其他',
      title: json['title'] ?? '',
    );
  }
}
