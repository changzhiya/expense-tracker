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

    if (result != null && result.files.single.path != null) {
      await ref.read(importProvider.notifier).importFile(
        result.files.single.path!,
      );

      if (context.mounted) {
        final state = ref.read(importProvider);
        if (state.stage == ImportStage.done) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('导入成功：${state.totalCount} 条账单'),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('导入失败：${state.errorMessage ?? "未知错误"}')),
          );
        }
      }
    }
  }
}
