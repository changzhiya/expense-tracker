import '../../../core/database/app_database.dart';
import '../../../core/network/api_client.dart';
import 'prompt_templates.dart';

class ChatRepository {
  final ApiClient _apiClient;
  final AppDatabase _db;

  ChatRepository(this._apiClient, this._db);

  /// Send the conversation to the AI and parse the structured response.
  Future<ChatResponse> sendMessage(List<ApiChatMessage> messages) {
    return _apiClient.chat(
      systemPrompt: systemPrompt,
      messages: messages,
    );
  }

  /// Persist a bill recognised by the AI into the local database.
  Future<int> saveBillData(BillData billData) {
    return _db.insertTransaction(
      time: DateTime.now(),
      amount: billData.amount,
      title: billData.title,
      category: billData.category,
      type: billData.type == '收入' ? 'income' : 'expense',
      source: 'ai_chat',
    );
  }

  /// 保存一条聊天消息到数据库。
  Future<int> saveChatMessage({
    required String role,
    required String content,
    bool isTracking = false,
  }) {
    return _db.insertChatMessage(
      role: role,
      content: content,
      isTracking: isTracking,
    );
  }

  /// 加载最近的聊天消息。
  Future<List<ChatMessageData>> loadRecentMessages({int limit = 100}) {
    return _db.getChatMessages(limit: limit);
  }

  /// 清空聊天记录。
  Future<void> clearHistory() {
    return _db.deleteAllChatMessages();
  }
}
