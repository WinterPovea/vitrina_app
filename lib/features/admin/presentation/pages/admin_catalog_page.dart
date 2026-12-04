import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../domain/entities/admin_category.dart';
import '../../domain/entities/admin_service.dart';
import '../../domain/repositories/admin_repository.dart';
import '../viewmodels/admin_catalog_view_model.dart';
import '../widgets/category_form_sheet.dart';
import '../widgets/service_form_sheet.dart';

class AdminCatalogPage extends StatelessWidget {
  const AdminCatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => AdminCatalogViewModel(c.read<AdminRepository>())..load(),
      child: const _AdminCatalogView(),
    );
  }
}

class _AdminCatalogView extends StatefulWidget {
  const _AdminCatalogView();

  @override
  State<_AdminCatalogView> createState() => _AdminCatalogViewState();
}

class _AdminCatalogViewState extends State<_AdminCatalogView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(() {
        if (mounted) setState(() {});
      });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openServiceForm(
    AdminCatalogViewModel vm, {
    AdminService? existing,
  }) async {
    final saved = await showServiceFormSheet(
      context,
      viewModel: vm,
      existing: existing,
    );
    if (!mounted) return;
    if (saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Servicio creado.' : 'Servicio actualizado.',
          ),
        ),
      );
    }
  }

  Future<void> _openCategoryForm(
    AdminCatalogViewModel vm, {
    AdminCategory? existing,
  }) async {
    final saved = await showCategoryFormSheet(
      context,
      viewModel: vm,
      existing: existing,
    );
    if (!mounted) return;
    if (saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null ? 'Categoría creada.' : 'Categoría actualizada.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmToggleService(
    AdminCatalogViewModel vm,
    AdminService service,
  ) async {
    final nextActive = !service.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          nextActive ? '¿Activar servicio?' : '¿Desactivar servicio?',
        ),
        content: Text(
          nextActive
              ? '"${service.name}" volverá a mostrarse en el catálogo de clientes.'
              : '"${service.name}" se ocultará del catálogo de clientes sin afectar turnos ya registrados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: nextActive
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: Theme.of(dialogContext).colorScheme.error,
                    foregroundColor:
                        Theme.of(dialogContext).colorScheme.onError,
                  ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(nextActive ? 'Activar' : 'Desactivar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ok = await vm.setServiceActive(service.id, nextActive);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextActive ? 'Servicio activado.' : 'Servicio desactivado.',
          ),
        ),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  ViewStatus _statusForList(ViewStatus base, bool isEmpty) {
    return switch (base) {
      ViewStatus.idle || ViewStatus.loading => ViewStatus.loading,
      ViewStatus.error => ViewStatus.error,
      ViewStatus.empty || ViewStatus.data =>
        isEmpty ? ViewStatus.empty : ViewStatus.data,
    };
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminCatalogViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isServicesTab = _tabController.index == 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicios y categorías'),
        actions: [
          IconButton(
            tooltip: 'Actualizar catálogo',
            onPressed: vm.status == ViewStatus.loading ? null : vm.load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Servicios'),
            Tab(text: 'Categorías'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            isServicesTab ? _openServiceForm(vm) : _openCategoryForm(vm),
        icon: const Icon(Icons.add),
        label: Text(isServicesTab ? 'Nuevo servicio' : 'Nueva categoría'),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildServicesTab(vm, theme, scheme),
              _buildCategoriesTab(vm, theme, scheme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServicesTab(
    AdminCatalogViewModel vm,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final status = _statusForList(vm.status, vm.services.isEmpty);
    return RefreshIndicator(
      onRefresh: vm.load,
      child: status == ViewStatus.empty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: AsyncStateView(
                    status: ViewStatus.empty,
                    emptyMessage: 'Aún no hay servicios registrados.',
                    emptyIcon: Icons.design_services_outlined,
                    dataBuilder: (_) => const SizedBox.shrink(),
                  ),
                ),
              ),
            )
          : AsyncStateView(
              status: status,
              errorMessage: vm.errorMessage,
              canRetry: vm.canRetry,
              onRetry: vm.load,
              emptyMessage: 'Aún no hay servicios registrados.',
              emptyIcon: Icons.design_services_outlined,
              dataBuilder: (_) => ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.md,
                  AppSpacing.screen,
                  96,
                ),
                itemCount: vm.services.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, index) {
                  final svc = vm.services[index];
                  final categoryName = vm.categoryNameFor(svc.categoryId);
                  final isToggling = vm.togglingServiceId == svc.id;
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
                              Text(svc.name, style: theme.textTheme.titleMedium),
                              _StatusPill(isActive: svc.isActive),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${Formatters.duration(svc.durationMinutes)} · '
                            '${Formatters.price(svc.price)}'
                            '${categoryName == null ? '' : ' · $categoryName'}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          if (svc.description != null &&
                              svc.description!.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              svc.description!.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            alignment: WrapAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: isToggling
                                    ? null
                                    : () => _openServiceForm(vm, existing: svc),
                                style: OutlinedButton.styleFrom(
                                  minimumSize:
                                      const Size(0, AppSpacing.minTap),
                                ),
                                icon:
                                    const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Editar'),
                              ),
                              OutlinedButton.icon(
                                onPressed: isToggling
                                    ? null
                                    : () => _confirmToggleService(vm, svc),
                                style: OutlinedButton.styleFrom(
                                  minimumSize:
                                      const Size(0, AppSpacing.minTap),
                                  foregroundColor: svc.isActive
                                      ? scheme.error
                                      : Brand.success,
                                  side: BorderSide(
                                    color: (svc.isActive
                                            ? scheme.error
                                            : Brand.success)
                                        .withAlpha(110),
                                  ),
                                ),
                                icon: isToggling
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        svc.isActive
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        size: 18,
                                      ),
                                label: Text(
                                  svc.isActive ? 'Desactivar' : 'Activar',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildCategoriesTab(
    AdminCatalogViewModel vm,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    final status = _statusForList(vm.status, vm.categories.isEmpty);
    return RefreshIndicator(
      onRefresh: vm.load,
      child: status == ViewStatus.empty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: AsyncStateView(
                    status: ViewStatus.empty,
                    emptyMessage: 'Aún no hay categorías registradas.',
                    emptyIcon: Icons.category_outlined,
                    dataBuilder: (_) => const SizedBox.shrink(),
                  ),
                ),
              ),
            )
          : AsyncStateView(
              status: status,
              errorMessage: vm.errorMessage,
              canRetry: vm.canRetry,
              onRetry: vm.load,
              emptyMessage: 'Aún no hay categorías registradas.',
              emptyIcon: Icons.category_outlined,
              dataBuilder: (_) => ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.md,
                  AppSpacing.screen,
                  96,
                ),
                itemCount: vm.categories.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (_, index) {
                  final cat = vm.categories[index];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      title: Text(cat.name, style: theme.textTheme.titleMedium),
                      subtitle: Text(
                        'Orden: ${cat.sortOrder}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Editar categoría',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openCategoryForm(vm, existing: cat),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final label = isActive ? 'Activo' : 'Inactivo';
    final fg = isActive ? Brand.success : scheme.onSurfaceVariant;
    final bg = isActive ? Brand.successSoft : scheme.surfaceContainerHighest;

    return Semantics(
      label: 'Estado: $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: fg.withAlpha(90)),
        ),
        child: Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: fg,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
