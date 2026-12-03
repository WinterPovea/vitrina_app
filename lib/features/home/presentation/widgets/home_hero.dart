import 'package:flutter/material.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../organization/domain/entities/organization.dart';

/// Cabecera editorial de inicio: tarjeta de alto contraste con la identidad
/// de la organización y el CTA principal.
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
    final kickerColor = scheme.onPrimary.withValues(alpha: 0.85);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.primary.withValues(alpha: 0.88)],
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined, size: 14, color: kickerColor),
              const SizedBox(width: AppSpacing.xs + 2),
              Flexible(
                child: Text(
                  'VITRINA DE SERVICIOS',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(color: kickerColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            header: true,
            child: Text(
              orgName,
              style: theme.textTheme.headlineLarge?.copyWith(color: scheme.onPrimary),
            ),
          ),
          if (tagline != null && tagline.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              tagline,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onPrimary.withValues(alpha: 0.9),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          // Se reutiliza AppButton invirtiendo localmente el esquema de color para
          // obtener un botón claro (surface) con texto/icono en primary sobre el fondo oscuro.
          Theme(
            data: theme.copyWith(
              colorScheme: scheme.copyWith(primary: scheme.surface, onPrimary: scheme.primary),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
              child: AppButton(
                label: 'Explorar servicios',
                icon: Icons.arrow_forward,
                onPressed: onExplore,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
