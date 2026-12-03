import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/specialist_card.dart';
import '../../../specialists/domain/repositories/specialist_repository.dart';
import '../../domain/entities/service.dart';
import '../viewmodels/service_specialists_view_model.dart';

/// Hoja inferior con los especialistas que ofrecen un servicio.
class ServiceSpecialistsSheet extends StatelessWidget {
  const ServiceSpecialistsSheet({super.key, required this.service});

  final Service service;

  static Future<void> show(BuildContext context, Service service) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSpacing.radiusSheet)),
      ),
      builder: (_) => ServiceSpecialistsSheet(service: service),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) =>
          ServiceSpecialistsViewModel(c.read<SpecialistRepository>())..load(service.id),
      child: _SheetBody(service: service),
    );
  }
}

class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final vm = context.watch<ServiceSpecialistsViewModel>();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, AppSpacing.lg, AppSpacing.screen, AppSpacing.md),
            child: Text(service.name, style: theme.textTheme.titleLarge),
          ),
          Expanded(
            child: AsyncStateView(
              status: vm.status,
              errorMessage: vm.errorMessage,
              canRetry: vm.canRetry,
              onRetry: () => vm.load(service.id),
              emptyMessage: 'Aún no hay especialistas para este servicio.',
              emptyIcon: Icons.person_search_outlined,
              dataBuilder: (_) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.lg),
                itemCount: vm.specialists.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) {
                  final s = vm.specialists[i];
                  return SpecialistCard(
                    specialist: s,
                    onTap: () {
                      final router = GoRouter.of(context);
                      Navigator.of(context).pop();
                      router.push(AppRoutes.book(s.id, serviceId: service.id));
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
