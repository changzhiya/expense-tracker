import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../ai_chat/providers/chat_providers.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../data/import_repository.dart';

final importRepositoryProvider = Provider<ImportRepository>((ref) {
  return ImportRepository(
    ref.watch(databaseProvider),
    ref.watch(apiClientProvider), // apiClientProvider 来自 chat_providers.dart
  );
});

final importProvider =
    StateNotifierProvider<ImportNotifier, ImportState>((ref) {
  return ImportNotifier(ref.watch(importRepositoryProvider));
});

/// 导入阶段
enum ImportStage {
  idle,
  parsing,
  aiProcessing,
  saving,
  done,
  error,
}

/// 导入状态
class ImportState {
  final ImportStage stage;
  final String? errorMessage;
  final int? totalCount;
  final int? aiClassifiedCount;

  const ImportState({
    this.stage = ImportStage.idle,
    this.errorMessage,
    this.totalCount,
    this.aiClassifiedCount,
  });
}

class ImportNotifier extends StateNotifier<ImportState> {
  final ImportRepository _repository;

  ImportNotifier(this._repository) : super(const ImportState());

  Future<void> importFile(String filePath) async {
    // 阶段 1: 解析文件
    state = const ImportState(stage: ImportStage.parsing);

    try {
      // 阶段 2: AI 分类 + 入库（在 repository 内部完成）
      state = const ImportState(stage: ImportStage.aiProcessing);

      final result = await _repository.importFile(filePath);

      // 阶段 3: 完成
      state = ImportState(
        stage: ImportStage.done,
        totalCount: result.transactions.length,
        aiClassifiedCount: result.aiClassifiedCount,
      );
    } catch (e) {
      state = ImportState(
        stage: ImportStage.error,
        errorMessage: e.toString(),
      );
    }
  }

  void reset() {
    state = const ImportState();
  }
}
