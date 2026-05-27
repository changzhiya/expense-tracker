import 'package:flutter/material.dart';

class CategoryConfig {
  final String name;
  final IconData icon;
  final Color color;

  const CategoryConfig(this.name, this.icon, this.color);
}

// 支出分类
const List<CategoryConfig> expenseCategories = [
  CategoryConfig('餐饮美食', Icons.restaurant, Color(0xFFF7A7A3)),
  CategoryConfig('交通出行', Icons.directions_car, Color(0xFFA9D98D)),
  CategoryConfig('休闲娱乐', Icons.sports_esports, Color(0xFFF3C84B)),
  CategoryConfig('日用百货', Icons.shopping_bag, Color(0xFFF7A7A3)),
  CategoryConfig('住房物业', Icons.home, Color(0xFFA9D98D)),
  CategoryConfig('转账红包', Icons.send, Color(0xFFF3C84B)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];

// 收入分类
const List<CategoryConfig> incomeCategories = [
  CategoryConfig('工资薪水', Icons.account_balance_wallet, Color(0xFFA9D98D)),
  CategoryConfig('奖金', Icons.emoji_events, Color(0xFFF3C84B)),
  CategoryConfig('投资理财', Icons.trending_up, Color(0xFFA9D98D)),
  CategoryConfig('兼职副业', Icons.work, Color(0xFFF3C84B)),
  CategoryConfig('红包', Icons.card_giftcard, Color(0xFFF7A7A3)),
  CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
];
