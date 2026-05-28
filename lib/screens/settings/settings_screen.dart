import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../features/import/providers/import_providers.dart';
import 'ai_config_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(Icons.person_outline, color: AppColors.primary, size: 28),
                SizedBox(width: 12),
                Text(
                  '我的',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                const SizedBox(height: 20),

                // 导入账单
                _buildMenuItem(
                  icon: Icons.file_upload,
                  title: '导入账单',
                  subtitle: '支持微信、支付宝 CSV/Excel 文件',
                  onTap: () => _importFile(context, ref),
                ),

                const Divider(color: AppColors.dividerLight, height: 1),

                // AI 配置
                _buildMenuItem(
                  icon: Icons.settings,
                  title: 'AI 配置',
                  subtitle: '配置 API Key 和模型',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AiConfigScreen()),
                    );
                  },
                ),

                const Divider(color: AppColors.dividerLight, height: 1),

                // 关于
                _buildMenuItem(
                  icon: Icons.info_outline,
                  title: '关于',
                  subtitle: '版本 1.0.0',
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        title,
        style: const TextStyle(color: AppColors.textPrimary),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
      onTap: onTap,
    );
  }

  Future<void> _importFile(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'xlsx', 'xls'],
    );

    if (result == null || result.files.single.path == null) return;

    final filePath = result.files.single.path!;

    // 显示加载对话框
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ImportLoadingDialog(),
    );

    // 监听导入状态，更新对话框文字
    final sub = ref.listenManual<ImportState>(importProvider, (prev, next) {
      final ctx = context;
      if (!ctx.mounted) return;
      // 通过 Navigator 找到对话框并更新
      final dialogState = ctx.findAncestorStateOfType<_ImportLoadingDialogState>();
      dialogState?.updateMessage(next.message ?? _stageText(next.stage));
    });

    await ref.read(importProvider.notifier).importFile(filePath);

    sub.close();
    if (!context.mounted) return;

    Navigator.of(context).pop(); // 关闭对话框

    final state = ref.read(importProvider);
    if (state.stage == ImportStage.done) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入成功：${state.totalCount} 条账单')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：${state.errorMessage ?? "未知错误"}')),
      );
    }

    ref.read(importProvider.notifier).reset();
  }

  String _stageText(ImportStage stage) {
    switch (stage) {
      case ImportStage.parsing:
        return '正在解析文件...';
      case ImportStage.aiProcessing:
        return 'AI 智能分类中...';
      case ImportStage.saving:
        return '正在保存...';
      case ImportStage.done:
        return '导入完成';
      case ImportStage.error:
        return '导入失败';
      default:
        return '处理中...';
    }
  }
}

class _ImportLoadingDialog extends StatefulWidget {
  const _ImportLoadingDialog();

  @override
  State<_ImportLoadingDialog> createState() => _ImportLoadingDialogState();
}

class _ImportLoadingDialogState extends State<_ImportLoadingDialog> {
  String _message = '正在解析文件...';

  void updateMessage(String msg) {
    if (mounted) setState(() => _message = msg);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _message,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
