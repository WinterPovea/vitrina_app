import 'package:flutter/material.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../appointments/presentation/widgets/appointment_status_chip.dart';
import '../../domain/entities/staff_appointment.dart';

class StaffAppointmentCard extends StatelessWidget {
  const StaffAppointmentCard({
    super.key,
    required this.appointment,
    this.isUpdating = false,
    this.onConfirm,
    this.onComplete,
    this.onCancel,
    this.onWhatsApp,
    this.onCall,
    this.currencySymbol = r'$',
  });

  final StaffAppointment appointment;
  final bool isUpdating;
  final VoidCallback? onConfirm;
  final VoidCallback? onComplete;
  final VoidCallback? onCancel;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onCall;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final phone = appointment.clientPhone?.trim();
    final hasPhone = phone != null && phone.isNotEmpty;
    final hasContact = hasPhone && (onWhatsApp != null || onCall != null);
    final hasActions =
        onConfirm != null || onComplete != null || onCancel != null;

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
              children: [
                Icon(
                  Icons.person_outline,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    appointment.clientName?.trim().isNotEmpty == true
                        ? appointment.clientName!.trim()
                        : 'Cliente',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (hasPhone) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(
                    Icons.phone_outlined,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      phone,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Row(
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
            if (hasContact) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  if (onWhatsApp != null)
                    OutlinedButton.icon(
                      onPressed: onWhatsApp,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTap),
                        backgroundColor: Brand.successSoft,
                        foregroundColor: Brand.success,
                        side: BorderSide(color: Brand.success.withAlpha(90)),
                      ),
                      icon: const Icon(Icons.chat_outlined, size: 18),
                      label: const Text('WhatsApp'),
                    ),
                  if (onCall != null)
                    OutlinedButton.icon(
                      onPressed: onCall,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTap),
                      ),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: const Text('Llamar'),
                    ),
                ],
              ),
            ],
            if (hasActions) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                alignment: WrapAlignment.end,
                children: [
                  if (onCancel != null)
                    OutlinedButton.icon(
                      onPressed: isUpdating ? null : onCancel,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTap),
                        foregroundColor: scheme.error,
                        side: BorderSide(color: scheme.error.withAlpha(110)),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Cancelar'),
                    ),
                  if (onConfirm != null)
                    FilledButton.icon(
                      onPressed: isUpdating ? null : onConfirm,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTap),
                      ),
                      icon: isUpdating
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Confirmar'),
                    ),
                  if (onComplete != null)
                    FilledButton.icon(
                      onPressed: isUpdating ? null : onComplete,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTap),
                      ),
                      icon: isUpdating
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : const Icon(Icons.task_alt_rounded, size: 18),
                      label: const Text('Completar'),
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
