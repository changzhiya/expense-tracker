import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Icon(Icons.bar_chart, color: AppColors.primary, size: 28),
                SizedBox(width: 12),
                Text(
                  '统计',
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
                '统计页面',
                style: TextStyle(fontSize: 16, color: AppColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
