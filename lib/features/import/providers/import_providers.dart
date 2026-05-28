import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../ai_chat/providers/chat_providers.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../data/import_repository.dart';

export '../data/import_repository.dart' show ImportStage;

final importRepositoryProvider = Provider<ImportRepository>((ref) {
  return ImportRepository(
    ref.watch(databaseProvider),
    ref.watch(apiClientProvider),
  );
});

final importProvider =
    StateNotifierProvider<ImportNotifier, ImportState>((ref) {
  return ImportNotifier(ref.watch(importRepositoryProvider));
});

/// 导入状态
class ImportState {
  final ImportStage stage;
  final String? errorMessage;
  final String? message;
  final int? totalCount;
  final int? processedCount;
  final int? aiClassifiedCount;

  const ImportState({
    this.stage = ImportStage.idle,
    this.errorMessage,
    this.message,
    this.totalCount,
    this.processedCount,
    this.aiClassifiedCount,
  });
}

class ImportNotifier extends StateNotifier<ImportState> {
  final ImportRepository _repository;

  ImportNotifier(this._repository) : super(const ImportState());

  Future<void> importFile(String filePath) async {
    try {
      final result = await _repository.importFile(
        filePath,
        onProgress: (stage, message) {
          if (mounted) {
            state = ImportState(stage: stage, message: message);
          }
        },
      );

      if (!mounted) return;
      state = ImportState(
        stage: ImportStage.done,
        message: '导入完成',
        totalCount: result.transactions.length,
        aiClassifiedCount: result.aiClassifiedCount,
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      print('[ImportNotifier] 导入失败: $msg');
      state = ImportState(
        stage: ImportStage.error,
        errorMessage: msg,
      );
    }
  }

  void reset() {
    state = const ImportState();
  }
}
