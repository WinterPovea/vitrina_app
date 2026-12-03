import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/avatar_image.dart';
import '../../domain/entities/review.dart';

/// Tarjeta individual de reseña: autor, fecha, calificación con estrellas y comentario.
class ReviewTile extends StatelessWidget {
  const ReviewTile({
    super.key,
    required this.review,
  });

  final Review review;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rawAuthor = review.authorName?.trim();
    final author = (rawAuthor == null || rawAuthor.isEmpty) ? 'Cliente' : rawAuthor;
    final comment = review.comment?.trim();
    final d = review.createdAt.toLocal();
    final formattedDate = '${d.day} de ${Formatters.monthName(d)} de ${d.year}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AvatarImage(name: author, radius: 18),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(author, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  container: true,
                  label: 'Calificación ${review.rating} de 5',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(5, (index) {
                      final filled = index < review.rating;
                      return Icon(
                        filled ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 18,
                        color: filled ? scheme.tertiary : scheme.onSurfaceVariant,
                      );
                    }),
                  ),
                ),
              ],
            ),
            if (comment != null && comment.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(comment, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
