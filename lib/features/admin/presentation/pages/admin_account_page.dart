import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/avatar_image.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../auth/presentation/viewmodels/auth_view_model.dart';
import '../../../profile/presentation/viewmodels/session_role_view_model.dart';

class AdminAccountPage extends StatelessWidget {
  const AdminAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final sessionRole = context.watch<SessionRoleViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final displayName = sessionRole.profile?.fullName?.trim().isNotEmpty == true
        ? sessionRole.profile!.fullName!.trim()
        : (auth.user?.fullName ?? 'Administrador');
    final email = auth.user?.email ?? '';
    final phone = sessionRole.profile?.phone?.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Cuenta')),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              Center(
                child: AvatarImage(
                  name: displayName.isEmpty ? email : displayName,
                  radius: 44,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                email,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (phone != null && phone.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  phone,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.secondary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Administrador',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Cerrar sesión',
                icon: Icons.logout,
                isLoading: auth.isSubmitting,
                onPressed: auth.signOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
