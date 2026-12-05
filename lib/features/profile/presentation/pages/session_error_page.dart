import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../auth/presentation/viewmodels/auth_view_model.dart';
import '../viewmodels/session_role_view_model.dart';

/// Pantalla de recuperación cuando falla la carga del perfil/rol de sesión.
class SessionErrorPage extends StatelessWidget {
  const SessionErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sessionRole = context.watch<SessionRoleViewModel>();
    final auth = context.watch<AuthViewModel>();
    final theme = Theme.of(context);
    final isLoading = sessionRole.status == RoleStatus.loading;

    return Scaffold(
      body: SafeArea(
        child: ResponsiveCenter(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    sessionRole.canRetry
                        ? Icons.wifi_off_rounded
                        : Icons.error_outline,
                    size: 52,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'No pudimos abrir tu sesión',
                    style: theme.textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      sessionRole.errorMessage,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Reintentar',
                    icon: Icons.refresh_rounded,
                    isLoading: isLoading,
                    onPressed: auth.isSubmitting ? null : sessionRole.load,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: auth.isSubmitting || isLoading
                        ? null
                        : auth.signOut,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSpacing.minTap),
                    ),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Cerrar sesión'),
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
