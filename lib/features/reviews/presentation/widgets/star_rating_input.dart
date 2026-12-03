import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';

/// Selector interactivo de calificación (1 a 5 estrellas) con objetivos táctiles ≥ 48 dp.
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
    this.enabled = true,
  });

  final int rating;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final value = index + 1;
        final selected = value <= rating;
        final tooltip = value == 1 ? '1 estrella' : '$value estrellas';

        return IconButton(
          tooltip: tooltip,
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTap,
            minHeight: AppSpacing.minTap,
          ),
          onPressed: enabled ? () => onChanged(value) : null,
          icon: Icon(
            selected ? Icons.star_rounded : Icons.star_outline_rounded,
            size: 32,
            color: selected ? scheme.tertiary : scheme.onSurfaceVariant,
          ),
        );
      }),
    );
  }
}
