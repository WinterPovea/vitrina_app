import 'package:flutter/material.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';

/// Barra inferior fija del perfil: botón dividido de contacto directo (WhatsApp / Llamar)
/// y acción principal para reservar turno.
class ContactBar extends StatelessWidget {
  const ContactBar({
    super.key,
    required this.onBook,
    this.whatsapp,
    this.phone,
    this.onWhatsApp,
    this.onCall,
    this.bookLabel = 'Reservar turno',
  });

  final VoidCallback onBook;
  final String? whatsapp;
  final String? phone;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onCall;
  final String bookLabel;

  bool get _hasWhatsApp => whatsapp != null && whatsapp!.trim().isNotEmpty && onWhatsApp != null;
  bool get _hasPhone => phone != null && phone!.trim().isNotEmpty && onCall != null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screen,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  if (_hasWhatsApp || _hasPhone) ...[
                    _SplitContactButton(
                      showWhatsApp: _hasWhatsApp,
                      showCall: _hasPhone,
                      onWhatsApp: onWhatsApp,
                      onCall: onCall,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: AppButton(
                      label: bookLabel,
                      icon: Icons.calendar_today_outlined,
                      onPressed: onBook,
                    ),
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

class _SplitContactButton extends StatelessWidget {
  const _SplitContactButton({
    required this.showWhatsApp,
    required this.showCall,
    this.onWhatsApp,
    this.onCall,
  });

  final bool showWhatsApp;
  final bool showCall;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppSpacing.minTap / 2);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showWhatsApp)
              _ContactHalfButton(
                tooltip: 'Contactar por WhatsApp',
                backgroundColor: Brand.successSoft,
                foregroundColor: Brand.success,
                icon: Icons.chat_rounded,
                onTap: onWhatsApp!,
              ),
            if (showWhatsApp && showCall)
              Container(
                width: 1,
                height: AppSpacing.minTap,
                color: scheme.outlineVariant,
              ),
            if (showCall)
              _ContactHalfButton(
                tooltip: 'Llamar al especialista',
                backgroundColor: scheme.surfaceContainerHighest,
                foregroundColor: scheme.onSurface,
                icon: Icons.call_outlined,
                onTap: onCall!,
              ),
          ],
        ),
      ),
    );
  }
}

class _ContactHalfButton extends StatelessWidget {
  const _ContactHalfButton({
    required this.tooltip,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: backgroundColor,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTap,
                minHeight: AppSpacing.minTap,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Icon(icon, color: foregroundColor, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
