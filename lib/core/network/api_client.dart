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
      print('[API] 请求地址: $url');
      print('[API] 模型: $_model');
      print('[API] API Key 长度: ${_apiKey.length}');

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

      print('[API] 响应状态码: ${response.statusCode}');
      print('[API] 响应长度: ${response.body.length}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        print('[API] AI 回复: $content');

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
        print('[API] 错误响应: ${response.body}');
        throw Exception('API 请求失败 (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      print('[API] 请求异常: $e');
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
