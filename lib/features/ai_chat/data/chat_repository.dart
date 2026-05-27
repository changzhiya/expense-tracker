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
}
