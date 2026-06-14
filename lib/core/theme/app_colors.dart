import 'package:flutter/material.dart';

class AppColors {
  // 背景色
  static const background = Color(0xFFF8F4EE);
  static const cardBackground = Color(0xFFFFFFFF);

  // 主色调
  static const primary = Color(0xFF4A3427);
  static const primaryLight = Color(0xFF7A6B5D);
  static const primaryMuted = Color(0xFFA89888);

  // 功能色
  static const yellow = Color(0xFFF3C84B);
  static const green = Color(0xFFA9D98D);
  static const pink = Color(0xFFF7A7A3);

  // 分割线
  static const divider = Color(0xFF4A3427);
  static const dividerLight = Color(0xFFF0EAE2);

  // 禁止纯黑，所有文字使用 primary 色
  static const textPrimary = Color(0xFF4A3427);
  static const textSecondary = Color(0xFF7A6B5D);
  // WCAG AA 对比度要求：至少 4.5:1（#6B5B4E 在 #F8F4EE 背景上对比度约 4.8:1）
  static const textMuted = Color(0xFF6B5B4E);
}
