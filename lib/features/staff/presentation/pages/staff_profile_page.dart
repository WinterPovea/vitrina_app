import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/avatar_image.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../auth/presentation/viewmodels/auth_view_model.dart';
import '../../domain/entities/staff_profile.dart';
import '../../domain/repositories/staff_repository.dart';
import '../viewmodels/staff_profile_view_model.dart';

class StaffProfilePage extends StatelessWidget {
  const StaffProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => StaffProfileViewModel(c.read<StaffRepository>())..load(),
      child: const _StaffProfileView(),
    );
  }
}

class _StaffProfileView extends StatefulWidget {
  const _StaffProfileView();

  @override
  State<_StaffProfileView> createState() => _StaffProfileViewState();
}

class _StaffProfileViewState extends State<_StaffProfileView> {
  final _formKey = GlobalKey<FormState>();
  final _displayName = TextEditingController();
  final _title = TextEditingController();
  final _bio = TextEditingController();
  final _avatarUrl = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _years = TextEditingController();

  String? _hydratedSpecialistId;

  @override
  void dispose() {
    _displayName.dispose();
    _title.dispose();
    _bio.dispose();
    _avatarUrl.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _years.dispose();
    super.dispose();
  }

  void _syncControllers(StaffProfile spec) {
    if (_hydratedSpecialistId == spec.id) return;
    _hydratedSpecialistId = spec.id;
    _displayName.text = spec.displayName;
    _title.text = spec.title ?? '';
    _bio.text = spec.bio ?? '';
    _avatarUrl.text = spec.avatarUrl ?? '';
    _phone.text = spec.phone ?? '';
    _whatsapp.text = spec.whatsapp ?? '';
    _years.text = spec.yearsExperience?.toString() ?? '';
  }

  Future<void> _submit(StaffProfileViewModel vm) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final yearsText = _years.text.trim();
    final years = yearsText.isEmpty ? null : int.tryParse(yearsText);

    final ok = await vm.save(
      displayName: _displayName.text,
      title: _title.text,
      bio: _bio.text,
      avatarUrl: _avatarUrl.text,
      phone: _phone.text,
      whatsapp: _whatsapp.text,
      yearsExperience: years,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil actualizado.')),
      );
    } else if (vm.saveError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.saveError!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StaffProfileViewModel>();
    final auth = context.watch<AuthViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spec = vm.specialist;

    if (spec != null) {
      _syncControllers(spec);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        actions: [
          IconButton(
            tooltip: 'Actualizar perfil',
            onPressed: vm.status == ViewStatus.loading
                ? null
                : () {
                    _hydratedSpecialistId = null;
                    vm.load();
                  },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.md,
              AppSpacing.screen,
              AppSpacing.xl,
            ),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      AvatarImage(
                        name: spec?.displayName ??
                            auth.user?.fullName ??
                            auth.user?.email ??
                            '?',
                        url: spec?.avatarUrl,
                        radius: 28,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              auth.user?.fullName ??
                                  spec?.displayName ??
                                  'Especialista',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              auth.user?.email ?? '',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rol: Especialista',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AsyncStateView(
                status: vm.status,
                errorMessage: vm.errorMessage,
                canRetry: vm.canRetry,
                onRetry: () {
                  _hydratedSpecialistId = null;
                  vm.load();
                },
                emptyMessage: 'No encontramos tu perfil profesional.',
                dataBuilder: (_) => Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader(title: 'Perfil profesional'),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Nombre visible',
                        controller: _displayName,
                        validator: (v) =>
                            Validators.required(v, field: 'El nombre visible'),
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Título profesional (opcional)',
                        controller: _title,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Biografía (opcional)',
                        controller: _bio,
                        maxLines: 3,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'URL de foto de perfil (opcional)',
                        controller: _avatarUrl,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Teléfono (opcional)',
                        controller: _phone,
                        validator: Validators.phone,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'WhatsApp (opcional)',
                        controller: _whatsapp,
                        validator: Validators.phone,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: 'Años de experiencia (opcional)',
                        controller: _years,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        validator: (value) {
                          final raw = value?.trim() ?? '';
                          if (raw.isEmpty) return null;
                          final n = int.tryParse(raw);
                          if (n == null || n < 0) {
                            return 'Ingresa un número entero válido (≥ 0)';
                          }
                          return null;
                        },
                      ),
                      if (vm.saveError != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            vm.saveError!,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(color: scheme.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Guardar cambios',
                        icon: Icons.save_outlined,
                        isLoading: vm.isSaving,
                        onPressed: () => _submit(vm),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              OutlinedButton.icon(
                onPressed: auth.isSubmitting ? null : auth.signOut,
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
    );
  }
}
