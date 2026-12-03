import 'package:flutter/material.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/avatar_image.dart';
import '../../../organization/domain/entities/organization.dart';

/// Cabecera editorial de inicio con identidad de la organización y CTA principal.
class HomeHero extends StatelessWidget {
  const HomeHero({
    super.key,
    required this.organization,
    required this.onExplore,
  });

  final Organization? organization;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final orgName = organization?.name ?? Brand.appName;
    final tagline = organization?.tagline;
    final logoUrl = organization?.logoUrl;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.surface,
            scheme.surfaceContainerHighest,
          ],
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (logoUrl != null && logoUrl.isNotEmpty) ...[
            AvatarImage(name: orgName, url: logoUrl, radius: 24),
            const SizedBox(height: AppSpacing.md),
          ],
          Semantics(
            header: true,
            child: Text(
              orgName,
              style: theme.textTheme.headlineLarge?.copyWith(color: scheme.primary),
            ),
          ),
          if (tagline != null && tagline.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              tagline,
              style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: 'Explorar servicios',
            icon: Icons.arrow_forward,
            onPressed: onExplore,
          ),
        ],
      ),
    );
  }
}
