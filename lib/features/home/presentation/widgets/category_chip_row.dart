import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_choice_chip.dart';
import '../../../services/domain/entities/category.dart';

/// Fila horizontal de categorías con chips accesibles.
class CategoryChipRow extends StatelessWidget {
  const CategoryChipRow({
    super.key,
    required this.categories,
    required this.onCategoryTap,
  });

  final List<Category> categories;
  final ValueChanged<Category> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.minTap + AppSpacing.sm,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final category = categories[index];
          return Center(
            child: AppChoiceChip(
              label: category.name,
              selected: false,
              onSelected: (_) => onCategoryTap(category),
            ),
          );
        },
      ),
    );
  }
}
