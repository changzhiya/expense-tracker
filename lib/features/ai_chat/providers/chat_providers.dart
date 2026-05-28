import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart' show ChatMessageData;
import '../../../core/network/api_client.dart';
import '../../../screens/settings/ai_config_screen.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../statistics/providers/statistics_providers.dart';
import '../data/chat_repository.dart';

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final apiClientProvider = Provider<ApiClient>((ref) {
  final settingsAsync = ref.watch(settingsServiceProvider);
  return settingsAsync.when(
    data: (settings) => ApiClient(
      baseUrl: settings.apiUrl,
      apiKey: settings.apiKey,
      model: settings.model,
    ),
    loading: () => ApiClient(
      baseUrl: 'https://api.deepseek.com/v1',
      apiKey: '',
      model: 'deepseek-chat',
    ),
    error: (_, __) => ApiClient(
      baseUrl: 'https://api.deepseek.com/v1',
      apiKey: '',
      model: 'deepseek-chat',
    ),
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
  return ChatNotifier(ref.watch(chatRepositoryProvider), ref);
});

// ---------------------------------------------------------------------------
// Chat UI message model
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
  final Ref _ref;

  ChatNotifier(this._repository, this._ref) : super([]) {
    _loadMessages();
  }

  /// 从数据库加载最近的聊天消息。
  Future<void> _loadMessages() async {
    final messages = await _repository.loadRecentMessages();
    state = messages.map((ChatMessageData m) => ChatUiMessage(
      id: m.id.toString(),
      role: m.role,
      content: m.content,
      timestamp: m.createdAt,
      isTracking: m.isTracking,
    )).toList();
  }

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

    // 持久化用户消息
    await _repository.saveChatMessage(
      role: 'user',
      content: text.trim(),
    );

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

      // 持久化 AI 回复
      await _repository.saveChatMessage(
        role: 'assistant',
        content: response.reply,
        isTracking: response.isTracking,
      );

      // If the AI identified a bill, persist it.
      if (response.isTracking && response.billData != null) {
        await _repository.saveBillData(response.billData!);

        // 刷新交易列表和统计数据
        _ref.invalidate(todayTransactionsProvider);
        _ref.invalidate(monthlyTransactionsProvider);
        _ref.invalidate(monthlyStatsProvider);
        _ref.invalidate(weekStatsProvider);

        final systemMessage = ChatUiMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: 'system',
          content: '已自动为您记录一笔账单',
          timestamp: DateTime.now(),
        );
        state = [...state, systemMessage];

        // 持久化系统消息
        await _repository.saveChatMessage(
          role: 'system',
          content: '已自动为您记录一笔账单',
        );
      }
    } catch (e) {
      String errorMsg;
      final errStr = e.toString();

      if (errStr.contains('API Key 未配置')) {
        errorMsg = '请先在「我的 → AI 配置」中配置 API Key';
      } else if (errStr.contains('SocketException') || errStr.contains('Connection refused')) {
        errorMsg = '无法连接到服务器，请检查网络或 API 地址是否正确';
      } else if (errStr.contains('401') || errStr.contains('Unauthorized')) {
        errorMsg = 'API Key 无效，请检查配置';
      } else if (errStr.contains('429')) {
        errorMsg = '请求过于频繁，请稍后再试';
      } else if (errStr.contains('TimeoutException')) {
        errorMsg = '请求超时，请检查网络连接';
      } else if (errStr.contains('HandshakeException') || errStr.contains('SSL')) {
        errorMsg = 'SSL 连接失败，请检查 API 地址是否使用 https';
      } else {
        errorMsg = '错误: ${errStr.length > 150 ? errStr.substring(0, 150) + '...' : errStr}';
      }

      final errorMessage = ChatUiMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'system',
        content: errorMsg,
        timestamp: DateTime.now(),
      );
      state = [...state, errorMessage];

      // 持久化错误消息
      await _repository.saveChatMessage(
        role: 'system',
        content: errorMsg,
      );
    }
  }

  Future<void> clearChat() async {
    state = [];
    await _repository.clearHistory();
  }
}
