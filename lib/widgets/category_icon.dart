import 'package:flutter/material.dart';
import '../core/constants/categories.dart';

class CategoryIcon extends StatelessWidget {
  final String categoryName;
  final double size;

  const CategoryIcon({
    super.key,
    required this.categoryName,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final allCategories = [...defaultExpenseCategories, ...defaultIncomeCategories];
    final category = allCategories.firstWhere(
      (c) => c.name == categoryName,
      orElse: () => const CategoryConfig('其他', Icons.more_horiz, Color(0xFFA89888)),
    );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(size * 0.35),
      ),
      child: Icon(category.icon, color: category.color, size: size * 0.5),
    );
  }
}
