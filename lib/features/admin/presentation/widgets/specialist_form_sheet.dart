import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../domain/entities/admin_specialist.dart';
import '../viewmodels/admin_specialists_view_model.dart';

/// Hoja modal para agregar (por correo) o editar un especialista.
Future<bool?> showSpecialistFormSheet(
  BuildContext context, {
  required AdminSpecialistsViewModel viewModel,
  AdminSpecialist? existing,
}) {
  viewModel.clearActionError();
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusSheet),
      ),
    ),
    builder: (_) => ChangeNotifierProvider<AdminSpecialistsViewModel>.value(
      value: viewModel,
      child: _SpecialistFormContent(existing: existing),
    ),
  );
}

class _SpecialistFormContent extends StatefulWidget {
  const _SpecialistFormContent({this.existing});

  final AdminSpecialist? existing;

  @override
  State<_SpecialistFormContent> createState() => _SpecialistFormContentState();
}

class _SpecialistFormContentState extends State<_SpecialistFormContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  late final TextEditingController _displayName;
  late final TextEditingController _title;
  late final TextEditingController _bio;
  late final TextEditingController _avatarUrl;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late final TextEditingController _years;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _email = TextEditingController();
    _displayName = TextEditingController(text: s?.displayName ?? '');
    _title = TextEditingController(text: s?.title ?? '');
    _bio = TextEditingController(text: s?.bio ?? '');
    _avatarUrl = TextEditingController(text: s?.avatarUrl ?? '');
    _phone = TextEditingController(text: s?.phone ?? '');
    _whatsapp = TextEditingController(text: s?.whatsapp ?? '');
    _years = TextEditingController(text: s?.yearsExperience?.toString() ?? '');
  }

  @override
  void dispose() {
    _email.dispose();
    _displayName.dispose();
    _title.dispose();
    _bio.dispose();
    _avatarUrl.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _years.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final vm = context.read<AdminSpecialistsViewModel>();
    final yearsText = _years.text.trim();
    final years = yearsText.isEmpty ? null : int.tryParse(yearsText);

    final bool ok;
    if (_isEditing) {
      ok = await vm.updateSpecialist(
        specialistId: widget.existing!.id,
        displayName: _displayName.text,
        title: _title.text,
        bio: _bio.text,
        avatarUrl: _avatarUrl.text,
        phone: _phone.text,
        whatsapp: _whatsapp.text,
        yearsExperience: years,
      );
    } else {
      ok = await vm.addSpecialist(
        email: _email.text,
        displayName: _displayName.text,
        title: _title.text,
        bio: _bio.text,
        avatarUrl: _avatarUrl.text,
        phone: _phone.text,
        whatsapp: _whatsapp.text,
        yearsExperience: years,
      );
    }

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminSpecialistsViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.sm,
          AppSpacing.screen,
          AppSpacing.lg + keyboardInset,
        ),
        child: ResponsiveCenter(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing ? 'Editar especialista' : 'Agregar especialista',
                  style: theme.textTheme.headlineMedium,
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'La persona debe crear su cuenta en la app primero.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Correo de la cuenta registrada',
                    controller: _email,
                    validator: Validators.email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),
                ],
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
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      vm.actionError!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: _isEditing ? 'Guardar cambios' : 'Agregar especialista',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
