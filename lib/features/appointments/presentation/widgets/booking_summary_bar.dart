import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../services/domain/entities/service.dart';
import '../../domain/entities/appointment.dart';

class BookingSummaryBar extends StatelessWidget {
  const BookingSummaryBar({
    super.key,
    required this.service,
    required this.slot,
    required this.isSubmitting,
    required this.canSubmit,
    required this.onConfirm,
    this.currencySymbol = r'$',
  });

  final Service? service;
  final TimeSlot? slot;
  final bool isSubmitting;
  final bool canSubmit;
  final VoidCallback onConfirm;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (service != null || slot != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (service != null)
                                Text(
                                  service!.name,
                                  style: textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              if (slot != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  Formatters.dateLong(slot!.start),
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (service != null) ...[
                          const SizedBox(width: AppSpacing.md),
                          Text(
                            Formatters.price(service!.price, symbol: currencySymbol),
                            style: textTheme.titleMedium?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  AppButton(
                    label: 'Confirmar turno',
                    icon: Icons.check_circle_outline,
                    isLoading: isSubmitting,
                    onPressed: canSubmit ? onConfirm : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
