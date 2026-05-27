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
    final response = await _client.post(
      Uri.parse('$_baseUrl/chat/completions'),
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
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final content = data['choices'][0]['message']['content'];
      // The AI returns a JSON string embedded in the content; parse it.
      return ChatResponse.fromJson(jsonDecode(content));
    } else {
      throw Exception('API 请求失败: ${response.statusCode} ${response.body}');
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
