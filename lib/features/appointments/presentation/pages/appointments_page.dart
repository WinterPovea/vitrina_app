import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../reviews/presentation/widgets/review_form_sheet.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/appointment_repository.dart';
import '../viewmodels/appointments_view_model.dart';
import '../widgets/appointment_card.dart';

class AppointmentsPage extends StatelessWidget {
  const AppointmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) =>
          AppointmentsViewModel(c.read<AppointmentRepository>())..load(),
      child: const _AppointmentsView(),
    );
  }
}

enum _AppointmentsTab { upcoming, history }

class _AppointmentsView extends StatefulWidget {
  const _AppointmentsView();

  @override
  State<_AppointmentsView> createState() => _AppointmentsViewState();
}

class _AppointmentsViewState extends State<_AppointmentsView> {
  _AppointmentsTab _selectedTab = _AppointmentsTab.upcoming;
  GoRouterDelegate? _routerDelegate;
  String? _lastRefresh;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final router = GoRouter.maybeOf(context);
    if (router != null && _routerDelegate != router.routerDelegate) {
      _routerDelegate?.removeListener(_handleRouterChanged);
      _routerDelegate = router.routerDelegate;
      _routerDelegate!.addListener(_handleRouterChanged);
    }

    final currentRefresh = _readRefreshParam(useInheritedState: true);
    if (!_initialized) {
      _initialized = true;
      _lastRefresh = currentRefresh;
      return;
    }

    _triggerReloadIfChanged(currentRefresh);
  }

  @override
  void dispose() {
    _routerDelegate?.removeListener(_handleRouterChanged);
    super.dispose();
  }

  void _handleRouterChanged() {
    if (!mounted) return;
    final delegateUri = _routerDelegate?.currentConfiguration.uri;
    if (delegateUri == null || delegateUri.path != AppRoutes.appointments) {
      return;
    }
    _triggerReloadIfChanged(delegateUri.queryParameters[AppRoutes.refreshParam]);
  }

  String? _readRefreshParam({required bool useInheritedState}) {
    if (useInheritedState) {
      try {
        return GoRouterState.of(context)
            .uri
            .queryParameters[AppRoutes.refreshParam];
      } catch (_) {
        // Permite montar la vista en widget tests sin GoRouter o fuera de ruta activa.
      }
    }
    final delegateUri = _routerDelegate?.currentConfiguration.uri;
    if (delegateUri != null && delegateUri.path == AppRoutes.appointments) {
      return delegateUri.queryParameters[AppRoutes.refreshParam];
    }
    return null;
  }

  void _triggerReloadIfChanged(String? refreshValue) {
    if (refreshValue == null || refreshValue == _lastRefresh) return;
    _lastRefresh = refreshValue;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_selectedTab != _AppointmentsTab.upcoming) {
        setState(() => _selectedTab = _AppointmentsTab.upcoming);
      }
      context.read<AppointmentsViewModel>().load();
    });
  }

  Future<void> _confirmCancel(
    AppointmentsViewModel vm,
    Appointment appointment,
  ) async {
    final serviceTitle = appointment.serviceName ?? 'este turno';
    final dateLabel = Formatters.dateLong(appointment.startAt);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cancelar turno?'),
        content: Text(
          'Se cancelará "$serviceTitle" programado para el $dateLabel. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Volver'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final cancelled = await vm.cancel(appointment.id);
    if (!mounted) return;

    if (cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Turno cancelado.')),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  Future<void> _openReview(Appointment appointment) async {
    final created = await showReviewFormSheet(
      context,
      appointmentId: appointment.id,
      specialistId: appointment.specialistId,
    );
    if (!mounted) return;
    if (created == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gracias por tu reseña')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AppointmentsViewModel>();
    final isUpcoming = _selectedTab == _AppointmentsTab.upcoming;
    final items = isUpcoming ? vm.upcoming : vm.history;

    final effectiveStatus = switch (vm.status) {
      ViewStatus.idle || ViewStatus.loading => ViewStatus.loading,
      ViewStatus.error => ViewStatus.error,
      ViewStatus.empty || ViewStatus.data =>
        items.isEmpty ? ViewStatus.empty : ViewStatus.data,
    };

    final emptyMessage = isUpcoming
        ? 'No tienes turnos próximos.'
        : 'Aún no tienes historial.';
    final emptyIcon =
        isUpcoming ? Icons.event_available_outlined : Icons.history_outlined;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis turnos'),
        actions: [
          IconButton(
            tooltip: 'Actualizar turnos',
            onPressed: vm.status == ViewStatus.loading ? null : vm.load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm,
                  AppSpacing.screen,
                  AppSpacing.sm,
                ),
                child: SegmentedButton<_AppointmentsTab>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    minimumSize: WidgetStatePropertyAll(
                      Size.fromHeight(AppSpacing.minTap),
                    ),
                  ),
                  segments: const [
                    ButtonSegment<_AppointmentsTab>(
                      value: _AppointmentsTab.upcoming,
                      icon: Icon(Icons.upcoming_outlined, size: 18),
                      label: Text('Próximos'),
                    ),
                    ButtonSegment<_AppointmentsTab>(
                      value: _AppointmentsTab.history,
                      icon: Icon(Icons.history_rounded, size: 18),
                      label: Text('Historial'),
                    ),
                  ],
                  selected: {_selectedTab},
                  onSelectionChanged: (selection) {
                    setState(() => _selectedTab = selection.first);
                  },
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: vm.load,
                  child: effectiveStatus == ViewStatus.empty
                      ? LayoutBuilder(
                          builder: (context, constraints) =>
                              SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: AsyncStateView(
                                status: ViewStatus.empty,
                                emptyMessage: emptyMessage,
                                emptyIcon: emptyIcon,
                                dataBuilder: (_) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        )
                      : AsyncStateView(
                          status: effectiveStatus,
                          errorMessage: vm.errorMessage,
                          canRetry: vm.canRetry,
                          onRetry: vm.load,
                          emptyMessage: emptyMessage,
                          emptyIcon: emptyIcon,
                          dataBuilder: (_) => ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screen,
                              AppSpacing.sm,
                              AppSpacing.screen,
                              AppSpacing.xl,
                            ),
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppSpacing.md),
                            itemBuilder: (_, index) {
                              final item = items[index];
                              return AppointmentCard(
                                appointment: item,
                                isCanceling: vm.cancelingId == item.id,
                                onCancel: vm.canCancel(item)
                                    ? () => _confirmCancel(vm, item)
                                    : null,
                                onReview:
                                    item.status == AppointmentStatus.completed
                                        ? () => _openReview(item)
                                        : null,
                              );
                            },
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
