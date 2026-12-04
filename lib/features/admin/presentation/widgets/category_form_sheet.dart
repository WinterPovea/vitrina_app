import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../domain/entities/admin_category.dart';
import '../viewmodels/admin_catalog_view_model.dart';

Future<bool?> showCategoryFormSheet(
  BuildContext context, {
  required AdminCatalogViewModel viewModel,
  AdminCategory? existing,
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
      child: _CategoryFormContent(existing: existing),
    ),
  );
}

class _CategoryFormContent extends StatefulWidget {
  const _CategoryFormContent({this.existing});

  final AdminCategory? existing;

  @override
  State<_CategoryFormContent> createState() => _CategoryFormContentState();
}

class _CategoryFormContentState extends State<_CategoryFormContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _sortOrder;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.existing?.name ?? '');
    _sortOrder = TextEditingController(
      text: (widget.existing?.sortOrder ?? 0).toString(),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final vm = context.read<AdminCatalogViewModel>();
    final order = int.parse(_sortOrder.text.trim());

    final ok = await vm.saveCategory(
      categoryId: widget.existing?.id,
      name: _name.text,
      sortOrder: order,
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
                  _isEditing ? 'Editar categoría' : 'Nueva categoría',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Nombre de la categoría',
                  controller: _name,
                  validator: (v) => Validators.required(v, field: 'El nombre'),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                AppTextField(
                  label: 'Orden de visualización',
                  controller: _sortOrder,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  validator: (value) {
                    if (int.tryParse(value?.trim() ?? '') == null) {
                      return 'Ingresa un número entero';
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
                  label: _isEditing ? 'Guardar cambios' : 'Crear categoría',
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
