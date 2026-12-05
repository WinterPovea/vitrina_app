import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/config/brand.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/avatar_image.dart';
import '../../../../shared/widgets/rating_badge.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../domain/entities/admin_specialist.dart';
import '../../domain/repositories/admin_repository.dart';
import '../viewmodels/admin_specialists_view_model.dart';
import '../widgets/specialist_form_sheet.dart';

class AdminSpecialistsPage extends StatelessWidget {
  const AdminSpecialistsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) =>
          AdminSpecialistsViewModel(c.read<AdminRepository>())..load(),
      child: const _AdminSpecialistsView(),
    );
  }
}

class _AdminSpecialistsView extends StatefulWidget {
  const _AdminSpecialistsView();

  @override
  State<_AdminSpecialistsView> createState() => _AdminSpecialistsViewState();
}

class _AdminSpecialistsViewState extends State<_AdminSpecialistsView> {
  Future<void> _openForm(
    AdminSpecialistsViewModel vm, {
    AdminSpecialist? existing,
  }) async {
    final saved = await showSpecialistFormSheet(
      context,
      viewModel: vm,
      existing: existing,
    );
    if (!mounted) return;
    if (saved == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Especialista agregado.'
                : 'Especialista actualizado.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmToggleActive(
    AdminSpecialistsViewModel vm,
    AdminSpecialist specialist,
  ) async {
    final nextActive = !specialist.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          nextActive ? '¿Activar especialista?' : '¿Desactivar especialista?',
        ),
        content: Text(
          nextActive
              ? '"${specialist.displayName}" volverá a mostrarse en el catálogo y recuperará el rol de especialista.'
              : '"${specialist.displayName}" dejará de aparecer en el catálogo público y su cuenta volverá al rol de cliente.',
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

    final ok = await vm.setActive(specialist.id, nextActive);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextActive
                ? 'Especialista activado.'
                : 'Especialista desactivado.',
          ),
        ),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminSpecialistsViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Especialistas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar especialistas',
            onPressed: vm.status == ViewStatus.loading ? null : vm.load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(vm),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Agregar especialista'),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: RefreshIndicator(
            onRefresh: vm.load,
            child: vm.status == ViewStatus.empty
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(minHeight: constraints.maxHeight),
                        child: AsyncStateView(
                          status: ViewStatus.empty,
                          emptyMessage:
                              'Aún no hay especialistas registrados en la organización.',
                          emptyIcon: Icons.groups_outlined,
                          dataBuilder: (_) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  )
                : AsyncStateView(
                    status: vm.status,
                    errorMessage: vm.errorMessage,
                    canRetry: vm.canRetry,
                    onRetry: vm.load,
                    emptyMessage:
                        'Aún no hay especialistas registrados en la organización.',
                    emptyIcon: Icons.groups_outlined,
                    dataBuilder: (_) => ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        AppSpacing.md,
                        AppSpacing.screen,
                        96,
                      ),
                      itemCount: vm.specialists.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (_, index) {
                        final s = vm.specialists[index];
                        final isToggling = vm.togglingId == s.id;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AvatarImage(
                                      name: s.displayName,
                                      url: s.avatarUrl,
                                      radius: 26,
                                    ),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: AppSpacing.sm,
                                            runSpacing: AppSpacing.xs,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                s.displayName,
                                                style:
                                                    theme.textTheme.titleMedium,
                                              ),
                                              _ActiveBadge(
                                                isActive: s.isActive,
                                              ),
                                            ],
                                          ),
                                          if (s.title != null &&
                                              s.title!.isNotEmpty) ...[
                                            const SizedBox(height: 2),
                                            Text(
                                              s.title!,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: AppSpacing.xs),
                                          RatingBadge(
                                            rating: s.avgRating,
                                            count: s.reviewCount,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.sm,
                                  alignment: WrapAlignment.end,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: isToggling
                                          ? null
                                          : () => _openForm(vm, existing: s),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize:
                                            const Size(0, AppSpacing.minTap),
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Editar'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: isToggling
                                          ? null
                                          : () => _confirmToggleActive(vm, s),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize:
                                            const Size(0, AppSpacing.minTap),
                                        foregroundColor: s.isActive
                                            ? scheme.error
                                            : Brand.success,
                                        side: BorderSide(
                                          color: (s.isActive
                                                  ? scheme.error
                                                  : Brand.success)
                                              .withAlpha(110),
                                        ),
                                      ),
                                      icon: isToggling
                                          ? SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: scheme.primary,
                                              ),
                                            )
                                          : Icon(
                                              s.isActive
                                                  ? Icons.block_outlined
                                                  : Icons.check_circle_outline,
                                              size: 18,
                                            ),
                                      label: Text(
                                        s.isActive ? 'Desactivar' : 'Activar',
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
          ),
        ),
      ),
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  const _ActiveBadge({required this.isActive});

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
