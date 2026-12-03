import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../../shared/widgets/specialist_card.dart';
import '../../../services/presentation/pages/services_tab.dart';
import '../viewmodels/specialist_list_view_model.dart';

/// Pantalla con dos pestañas: "Por especialistas" y "Por servicios".
class SpecialistsPage extends StatelessWidget {
  const SpecialistsPage({super.key});

  static const double _tabHeight = 44;
  static const double _capsulePadding = 4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Especialistas y servicios'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(_tabHeight + _capsulePadding * 2 + AppSpacing.sm),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.sm),
              child: Container(
                padding: const EdgeInsets.all(_capsulePadding),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusInput),
                ),
                child: TabBar(
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  splashBorderRadius: BorderRadius.circular(AppSpacing.radiusInput - _capsulePadding),
                  labelColor: scheme.primary,
                  unselectedLabelColor: scheme.onSurfaceVariant,
                  labelStyle: theme.textTheme.labelLarge,
                  unselectedLabelStyle: theme.textTheme.labelLarge,
                  indicator: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusInput - _capsulePadding),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.shadow.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  tabs: const [
                    _CapsuleTab(icon: Icons.groups_outlined, label: 'Por especialistas', height: _tabHeight),
                    _CapsuleTab(icon: Icons.grid_view_outlined, label: 'Por servicios', height: _tabHeight),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: const SafeArea(
          child: TabBarView(
            children: [
              _SpecialistsTab(),
              ServicesTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapsuleTab extends StatelessWidget {
  const _CapsuleTab({required this.icon, required this.label, required this.height});

  final IconData icon;
  final String label;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Tab(
      height: height,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: AppSpacing.xs + 2),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class _SpecialistsTab extends StatefulWidget {
  const _SpecialistsTab();

  @override
  State<_SpecialistsTab> createState() => _SpecialistsTabState();
}

class _SpecialistsTabState extends State<_SpecialistsTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SpecialistListViewModel>();
    return ResponsiveCenter(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, AppSpacing.md, AppSpacing.screen, AppSpacing.md),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: vm.search,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre o especialidad',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: vm.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          vm.search('');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: AsyncStateView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              canRetry: vm.canRetry,
              onRetry: vm.load,
              emptyMessage: 'No encontramos especialistas.',
              emptyIcon: Icons.search_off,
              dataBuilder: (_) => RefreshIndicator(
                onRefresh: vm.load,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.lg),
                  itemCount: vm.specialists.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, i) {
                    final s = vm.specialists[i];
                    return SpecialistCard(
                      specialist: s,
                      onTap: () => context.push(AppRoutes.specialistDetail(s.id)),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
