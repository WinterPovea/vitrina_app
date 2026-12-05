import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../services/domain/repositories/service_repository.dart';
import '../../domain/repositories/staff_repository.dart';
import '../viewmodels/staff_services_view_model.dart';

class StaffServicesPage extends StatelessWidget {
  const StaffServicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => StaffServicesViewModel(
        c.read<StaffRepository>(),
        c.read<ServiceRepository>(),
      )..load(),
      child: const _StaffServicesView(),
    );
  }
}

class _StaffServicesView extends StatefulWidget {
  const _StaffServicesView();

  @override
  State<_StaffServicesView> createState() => _StaffServicesViewState();
}

class _StaffServicesViewState extends State<_StaffServicesView> {
  Future<void> _onToggle(
    StaffServicesViewModel vm,
    StaffServiceItem item,
    bool value,
  ) async {
    final ok = await vm.toggleOffered(item.service.id, value);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Agregado a tus servicios.'
                : 'Quitado de tus servicios.',
          ),
        ),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  Future<void> _editPrice(
    StaffServicesViewModel vm,
    StaffServiceItem item,
  ) async {
    final action = await showDialog<_PriceDialogResult>(
      context: context,
      builder: (_) => _PriceOverrideDialog(item: item),
    );

    if (action == null || !mounted) return;

    final ok = await vm.savePriceOverride(item.service.id, action.price);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Precio actualizado.')),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StaffServicesViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis servicios'),
        actions: [
          IconButton(
            tooltip: 'Actualizar servicios',
            onPressed: vm.status == ViewStatus.loading ? null : vm.load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: RefreshIndicator(
            onRefresh: vm.load,
            child: AsyncStateView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              canRetry: vm.canRetry,
              onRetry: vm.load,
              emptyMessage: 'Aún no hay servicios activos en el catálogo.',
              emptyIcon: Icons.design_services_outlined,
              dataBuilder: (_) => ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.md,
                  AppSpacing.screen,
                  AppSpacing.xl,
                ),
                itemCount: vm.items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, index) {
                  final item = vm.items[index];
                  final isBusy = vm.busyServiceId == item.service.id;

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.service.name,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      '${Formatters.duration(item.service.durationMinutes)} · '
                                      'Base ${Formatters.price(item.service.price)}',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              if (isBusy)
                                const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              else
                                Semantics(
                                  label: 'Lo ofrezco: ${item.service.name}',
                                  child: Switch(
                                    value: item.isOffered,
                                    onChanged: vm.busyServiceId != null
                                        ? null
                                        : (v) => _onToggle(vm, item, v),
                                  ),
                                ),
                            ],
                          ),
                          if (item.isOffered) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  item.priceOverride != null
                                      ? 'Tu precio: ${Formatters.price(item.priceOverride!)}'
                                      : 'Tu precio: ${Formatters.price(item.service.price)} (base)',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: vm.busyServiceId != null
                                      ? null
                                      : () => _editPrice(vm, item),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize:
                                        const Size(0, AppSpacing.minTap),
                                  ),
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  label: Text(
                                    item.priceOverride != null
                                        ? 'Editar precio'
                                        : 'Precio propio',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PriceOverrideDialog extends StatefulWidget {
  const _PriceOverrideDialog({required this.item});

  final StaffServiceItem item;

  @override
  State<_PriceOverrideDialog> createState() => _PriceOverrideDialogState();
}

class _PriceOverrideDialogState extends State<_PriceOverrideDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.item.priceOverride?.toStringAsFixed(2) ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final raw = _controller.text.trim();
    final parsed =
        raw.isEmpty ? null : double.parse(raw.replaceAll(',', '.'));
    Navigator.of(context).pop(_PriceDialogResult(price: parsed));
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return AlertDialog(
      title: Text('Precio propio · ${item.service.name}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Precio base del catálogo: ${Formatters.price(item.service.price)}. '
              'Déjalo vacío para usar el precio base.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Precio propio (opcional)',
              controller: _controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final parsed = double.tryParse(text.replaceAll(',', '.'));
                if (parsed == null || parsed < 0) {
                  return 'Ingresa un monto válido (≥ 0)';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        if (item.priceOverride != null)
          TextButton(
            onPressed: () => Navigator.of(context)
                .pop(const _PriceDialogResult(price: null)),
            child: const Text('Usar base'),
          ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class _PriceDialogResult {
  const _PriceDialogResult({required this.price});
  final double? price;
}
