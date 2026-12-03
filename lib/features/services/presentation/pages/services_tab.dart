import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_choice_chip.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../../shared/widgets/service_card.dart';
import '../../domain/repositories/service_repository.dart';
import '../viewmodels/service_list_view_model.dart';
import '../widgets/service_specialists_sheet.dart';

/// Pestaña "Por servicios": chips de categoría + lista de servicios.
class ServicesTab extends StatelessWidget {
  const ServicesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ServiceListViewModel(c.read<ServiceRepository>())..load(),
      child: const _ServicesView(),
    );
  }
}

class _ServicesView extends StatelessWidget {
  const _ServicesView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ServiceListViewModel>();
    return ResponsiveCenter(
      child: Column(
        children: [
          SizedBox(
            height: AppSpacing.minTap + AppSpacing.sm,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              children: [
                _chip(
                  label: 'Todos',
                  selected: vm.selectedCategoryId == null,
                  onTap: () => vm.selectCategory(null),
                ),
                for (final c in vm.categories)
                  _chip(
                    label: c.name,
                    selected: vm.selectedCategoryId == c.id,
                    onTap: () => vm.selectCategory(c.id),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncStateView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              canRetry: vm.canRetry,
              onRetry: vm.load,
              emptyMessage: 'No hay servicios en esta categoría.',
              emptyIcon: Icons.search_off,
              dataBuilder: (_) => RefreshIndicator(
                onRefresh: vm.load,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.lg),
                  itemCount: vm.services.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, i) {
                    final service = vm.services[i];
                    return Semantics(
                      button: true,
                      label: 'Ver especialistas de ${service.name}',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                        onTap: () => ServiceSpecialistsSheet.show(context, service),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
                          child: ServiceCard(service: service),
                        ),
                      ),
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

  Widget _chip({required String label, required bool selected, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Center(
        child: AppChoiceChip(label: label, selected: selected, onSelected: (_) => onTap()),
      ),
    );
  }
}
