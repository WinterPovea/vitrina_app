import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/appointment.dart';
import 'appointment_status_chip.dart';

class AppointmentCard extends StatelessWidget {
  const AppointmentCard({
    super.key,
    required this.appointment,
    this.isCanceling = false,
    this.onCancel,
    this.onReview,
    this.currencySymbol = r'$',
  });

  final Appointment appointment;
  final bool isCanceling;
  final VoidCallback? onCancel;
  final VoidCallback? onReview;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final showReviewAction =
        appointment.status == AppointmentStatus.completed && onReview != null;
    final showCancelAction = onCancel != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 160),
                  child: Text(
                    appointment.serviceName ?? 'Servicio reservado',
                    style: textTheme.titleMedium,
                  ),
                ),
                AppointmentStatusChip(status: appointment.status),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.person_outline,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    appointment.specialistName ?? 'Especialista asignado',
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    Formatters.dateLong(appointment.startAt),
                    style: textTheme.bodyMedium,
                  ),
                ),
                if (appointment.price != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    Formatters.price(
                      appointment.price!,
                      symbol: currencySymbol,
                    ),
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
            if (appointment.notes != null &&
                appointment.notes!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 4,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                ),
                child: Text(
                  appointment.notes!.trim(),
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            if (showCancelAction || showReviewAction) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.end,
                children: [
                  if (showCancelAction)
                    OutlinedButton.icon(
                      onPressed: isCanceling ? null : onCancel,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTap),
                        foregroundColor: scheme.error,
                        side: BorderSide(color: scheme.error.withAlpha(110)),
                      ),
                      icon: isCanceling
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.error,
                              ),
                            )
                          : const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Cancelar turno'),
                    ),
                  if (showReviewAction)
                    OutlinedButton.icon(
                      onPressed: onReview,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTap),
                      ),
                      icon: const Icon(Icons.star_outline_rounded, size: 18),
                      label: const Text('Dejar reseña'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
