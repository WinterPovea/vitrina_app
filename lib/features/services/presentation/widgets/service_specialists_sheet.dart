import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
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
    final scheme = theme.colorScheme;
    final vm = context.watch<ServiceSpecialistsViewModel>();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.6,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Indicador de arrastre (decorativo).
          Center(
            child: ExcludeSemantics(
              child: Container(
                margin: const EdgeInsets.only(top: AppSpacing.md - 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, AppSpacing.md, AppSpacing.screen, AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(service.name, style: theme.textTheme.titleLarge),
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Row(
                  children: [
                    Icon(Icons.schedule, size: 16, color: scheme.onSurfaceVariant),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      Formatters.duration(service.durationMinutes),
                      style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const Spacer(),
                    Text(
                      Formatters.price(service.price),
                      style: theme.textTheme.headlineSmall?.copyWith(color: scheme.primary),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Divider(height: 1, color: scheme.outlineVariant),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Especialistas que ofrecen este servicio',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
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
