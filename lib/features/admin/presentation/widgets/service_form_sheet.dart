import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../domain/entities/admin_service.dart';
import '../viewmodels/admin_catalog_view_model.dart';

Future<bool?> showServiceFormSheet(
  BuildContext context, {
  required AdminCatalogViewModel viewModel,
  AdminService? existing,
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
    builder: (_) => ChangeNotifierProvider<AdminCatalogViewModel>.value(
      value: viewModel,
      child: _ServiceFormContent(existing: existing),
    ),
  );
}

class _ServiceFormContent extends StatefulWidget {
  const _ServiceFormContent({this.existing});

  final AdminService? existing;

  @override
  State<_ServiceFormContent> createState() => _ServiceFormContentState();
}

class _ServiceFormContentState extends State<_ServiceFormContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _duration;
  late final TextEditingController _price;
  late final TextEditingController _imageUrl;
  String? _selectedCategoryId;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final s = widget.existing;
    _name = TextEditingController(text: s?.name ?? '');
    _description = TextEditingController(text: s?.description ?? '');
    _duration = TextEditingController(
      text: s?.durationMinutes.toString() ?? '60',
    );
    _price = TextEditingController(
      text: s != null ? s.price.toStringAsFixed(2) : '',
    );
    _imageUrl = TextEditingController(text: s?.imageUrl ?? '');
    _selectedCategoryId = s?.categoryId;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _duration.dispose();
    _price.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final vm = context.read<AdminCatalogViewModel>();
    final duration = int.parse(_duration.text.trim());
    final price = double.parse(_price.text.trim().replaceAll(',', '.'));

    final ok = await vm.saveService(
      serviceId: widget.existing?.id,
      name: _name.text,
      durationMinutes: duration,
      price: price,
      description: _description.text,
      categoryId: _selectedCategoryId,
      imageUrl: _imageUrl.text,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminCatalogViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    final validCategoryIds = vm.categories.map((c) => c.id).toSet();
    final dropdownValue =
        (_selectedCategoryId != null &&
                validCategoryIds.contains(_selectedCategoryId))
            ? _selectedCategoryId
            : null;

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
                  _isEditing ? 'Editar servicio' : 'Nuevo servicio',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Nombre del servicio',
                  controller: _name,
                  validator: (v) => Validators.required(v, field: 'El nombre'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Descripción (opcional)',
                  controller: _description,
                  maxLines: 3,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String?>(
                  initialValue: dropdownValue,
                  decoration: const InputDecoration(
                    labelText: 'Categoría (opcional)',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Sin categoría'),
                    ),
                    for (final c in vm.categories)
                      DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(c.name),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedCategoryId = value),
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Duración (minutos)',
                  controller: _duration,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Ingresa una duración mayor a 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Precio base',
                  controller: _price,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    final parsed = double.tryParse(
                      (value?.trim() ?? '').replaceAll(',', '.'),
                    );
                    if (parsed == null || parsed < 0) {
                      return 'Ingresa un precio válido (≥ 0)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'URL de imagen (opcional)',
                  controller: _imageUrl,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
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
                  label: _isEditing ? 'Guardar cambios' : 'Crear servicio',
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
