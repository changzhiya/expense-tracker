import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../data/chat_repository.dart';

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final apiClientProvider = Provider<ApiClient>((ref) {
  // TODO: read from user settings / secure storage instead of hard-coding.
  return ApiClient(
    baseUrl: 'https://api.deepseek.com/v1',
    apiKey: 'YOUR_API_KEY',
    model: 'deepseek-chat',
  );
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(
    ref.watch(apiClientProvider),
    ref.watch(databaseProvider),
  );
});

final chatProvider =
    StateNotifierProvider<ChatNotifier, List<ChatUiMessage>>((ref) {
  return ChatNotifier(ref.watch(chatRepositoryProvider));
});

// ---------------------------------------------------------------------------
// Chat UI message model – differs from ApiChatMessage (adds id / timestamp).
// ---------------------------------------------------------------------------

class ChatUiMessage {
  final String id;
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final DateTime timestamp;
  final bool isTracking;

  const ChatUiMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.isTracking = false,
  });
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

class ChatNotifier extends StateNotifier<List<ChatUiMessage>> {
  final ChatRepository _repository;

  ChatNotifier(this._repository) : super([]);

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    // Append user message.
    final userMessage = ChatUiMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: text.trim(),
      timestamp: DateTime.now(),
    );
    state = [...state, userMessage];

    try {
      // Build the API message list (role + content only).
      final apiMessages = state
          .where((m) => m.role == 'user' || m.role == 'assistant')
          .map((m) => ApiChatMessage(role: m.role, content: m.content))
          .toList();

      final response = await _repository.sendMessage(apiMessages);

      // Append AI reply.
      final aiMessage = ChatUiMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'assistant',
        content: response.reply,
        timestamp: DateTime.now(),
        isTracking: response.isTracking,
      );
      state = [...state, aiMessage];

      // If the AI identified a bill, persist it.
      if (response.isTracking && response.billData != null) {
        await _repository.saveBillData(response.billData!);

        final systemMessage = ChatUiMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: 'system',
          content: '已自动为您记录一笔账单',
          timestamp: DateTime.now(),
        );
        state = [...state, systemMessage];
      }
    } catch (e) {
      final errorMessage = ChatUiMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'system',
        content: '抱歉，网络出了点小问题，请稍后再试',
        timestamp: DateTime.now(),
      );
      state = [...state, errorMessage];
    }
  }

  void clearChat() {
    state = [];
  }
}
