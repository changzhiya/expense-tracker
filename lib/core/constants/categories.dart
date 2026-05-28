import 'package:flutter/material.dart';
import '../database/app_database.dart';

class CategoryConfig {
  final String name;
  final IconData icon;
  final Color color;

  const CategoryConfig(this.name, this.icon, this.color);

  /// 为未在默认列表中找到的分类（如自定义分类）生成一个合理的回退配置。
  static CategoryConfig fallback(String name) {
    final colorIndex = name.hashCode.abs() % availableColors.length;
    return CategoryConfig(name, Icons.label, availableColors[colorIndex]);
  }
}

// 默认支出分类
const List<CategoryConfig> defaultExpenseCategories = [
  CategoryConfig('餐饮美食', Icons.restaurant, Color(0xFFF7A7A3)),
  CategoryConfig('交通出行', Icons.directions_car, Color(0xFFA9D98D)),
  CategoryConfig('休闲娱乐', Icons.sports_esports, Color(0xFFF3C84B)),
  CategoryConfig('日用百货', Icons.shopping_bag, Color(0xFFF7A7A3)),
  CategoryConfig('住房物业', Icons.home, Color(0xFFA9D98D)),
  CategoryConfig('转账红包', Icons.send, Color(0xFFF3C84B)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];

// 默认收入分类
const List<CategoryConfig> defaultIncomeCategories = [
  CategoryConfig('工资薪水', Icons.account_balance_wallet, Color(0xFFA9D98D)),
  CategoryConfig('奖金', Icons.emoji_events, Color(0xFFF3C84B)),
  CategoryConfig('投资理财', Icons.trending_up, Color(0xFFA9D98D)),
  CategoryConfig('兼职副业', Icons.work, Color(0xFFF3C84B)),
  CategoryConfig('红包', Icons.card_giftcard, Color(0xFFF7A7A3)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];

// 可选图标列表（预设 20 个常用 Material Icons）
const List<IconData> availableIcons = [
  Icons.restaurant,
  Icons.directions_car,
  Icons.sports_esports,
  Icons.shopping_bag,
  Icons.home,
  Icons.send,
  Icons.more_horiz,
  Icons.account_balance_wallet,
  Icons.emoji_events,
  Icons.trending_up,
  Icons.work,
  Icons.card_giftcard,
  Icons.flight,
  Icons.local_hospital,
  Icons.school,
  Icons.pets,
  Icons.fitness_center,
  Icons.music_note,
  Icons.coffee,
  Icons.brush,
];

// 可选颜色列表
const List<Color> availableColors = [
  Color(0xFFF7A7A3),
  Color(0xFFA9D98D),
  Color(0xFFF3C84B),
  Color(0xFFA89888),
  Color(0xFFB8D4E3),
  Color(0xFFD4A5D0),
  Color(0xFFF7C59F),
  Color(0xFF9ED4C3),
];

/// 获取合并后的分类列表（自定义分类在前，默认分类在后）。
Future<List<CategoryConfig>> getAllCategories(
  String type,
  AppDatabase db,
) async {
  final customList = await db.getCustomCategories(type);
  final defaults = type == 'expense'
      ? defaultExpenseCategories
      : defaultIncomeCategories;

  final customCategories = customList.map((c) => CategoryConfig(
    c.name,
    IconData(c.iconCode, fontFamily: 'MaterialIcons'),
    Color(c.color),
  )).toList();

  // 去重：如果自定义分类名称与默认分类相同，默认分类不显示
  final customNames = customCategories.map((c) => c.name).toSet();
  final filteredDefaults = defaults.where((c) => !customNames.contains(c.name)).toList();

  return [...customCategories, ...filteredDefaults];
}
