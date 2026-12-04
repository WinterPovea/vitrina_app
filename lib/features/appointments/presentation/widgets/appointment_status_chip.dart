import 'package:flutter/material.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/appointment.dart';

/// Etiqueta accesible del estado de un turno.
/// Nunca depende únicamente del color: siempre exhibe icono + texto en español con contraste ≥ 4.5:1.
class AppointmentStatusChip extends StatelessWidget {
  const AppointmentStatusChip({
    super.key,
    required this.status,
  });

  final AppointmentStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (label, icon, bgColor, borderColor, fgColor) = switch (status) {
      AppointmentStatus.pending => (
          'Pendiente',
          Icons.schedule_outlined,
          Brand.tertiary.withAlpha(36),
          Brand.tertiary,
          scheme.onSurface,
        ),
      AppointmentStatus.confirmed => (
          'Confirmado',
          Icons.check_circle_outline,
          Brand.successSoft,
          Brand.success.withAlpha(96),
          Brand.success,
        ),
      AppointmentStatus.completed => (
          'Completado',
          Icons.task_alt_rounded,
          scheme.surfaceContainerHighest,
          scheme.primary.withAlpha(90),
          scheme.primary,
        ),
      AppointmentStatus.cancelled => (
          'Cancelado',
          Icons.cancel_outlined,
          scheme.error.withAlpha(20),
          scheme.error.withAlpha(90),
          scheme.error,
        ),
    };

    return Semantics(
      label: 'Estado del turno: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs + 1,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fgColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: textTheme.labelLarge?.copyWith(color: fgColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
