import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(Icons.chat_bubble_outline, color: AppColors.primary, size: 28),
                SizedBox(width: 12),
                Text(
                  'AI 记账助手',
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
            child: Center(
              child: Text(
                'AI 聊天页面',
                style: TextStyle(fontSize: 16, color: AppColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
