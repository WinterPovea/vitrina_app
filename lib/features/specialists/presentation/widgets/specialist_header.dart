import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/avatar_image.dart';
import '../../../../shared/widgets/rating_badge.dart';
import '../../domain/entities/specialist.dart';

/// Cabecera del perfil del especialista: foto/iniciales, nombre, título,
/// calificación promedio, años de experiencia y biografía.
class SpecialistHeader extends StatelessWidget {
  const SpecialistHeader({
    super.key,
    required this.specialist,
  });

  final Specialist specialist;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = specialist.title?.trim();
    final bio = specialist.bio?.trim();
    final years = specialist.yearsExperience;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AvatarImage(
              name: specialist.displayName,
              url: specialist.avatarUrl,
              radius: 52,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              specialist.displayName,
              style: theme.textTheme.headlineLarge,
              textAlign: TextAlign.center,
            ),
            if (title != null && title.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                _InfoPill(
                  backgroundColor: scheme.surfaceContainerHighest,
                  child: RatingBadge(
                    rating: specialist.avgRating,
                    count: specialist.reviewCount,
                  ),
                ),
                if (years != null && years > 0)
                  _InfoPill(
                    backgroundColor: scheme.secondary.withValues(alpha: 0.45),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.workspace_premium_outlined,
                          size: 16,
                          color: scheme.onSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          years == 1 ? '1 año de experiencia' : '$years años de experiencia',
                          style: theme.textTheme.labelLarge?.copyWith(color: scheme.onSecondary),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            if (bio != null && bio.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                bio,
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.backgroundColor,
    required this.child,
  });

  final Color backgroundColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSheet),
      ),
      child: child,
    );
  }
}
