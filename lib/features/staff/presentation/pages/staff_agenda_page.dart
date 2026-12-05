import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/launchers.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../domain/entities/staff_appointment.dart';
import '../../domain/repositories/staff_repository.dart';
import '../viewmodels/staff_agenda_view_model.dart';
import '../widgets/staff_appointment_card.dart';

class StaffAgendaPage extends StatelessWidget {
  const StaffAgendaPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => StaffAgendaViewModel(c.read<StaffRepository>())..load(),
      child: const _StaffAgendaView(),
    );
  }
}

enum _AgendaTab { today, upcoming, history }

class _StaffAgendaView extends StatefulWidget {
  const _StaffAgendaView();

  @override
  State<_StaffAgendaView> createState() => _StaffAgendaViewState();
}

class _StaffAgendaViewState extends State<_StaffAgendaView> {
  _AgendaTab _selectedTab = _AgendaTab.today;

  Future<void> _changeStatus(
    StaffAgendaViewModel vm,
    StaffAppointment appointment,
    AppointmentStatus targetStatus,
    String successMessage,
  ) async {
    final ok = await vm.updateStatus(appointment.id, targetStatus);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  Future<void> _confirmCancel(
    StaffAgendaViewModel vm,
    StaffAppointment appointment,
  ) async {
    final serviceTitle = appointment.serviceName ?? 'este turno';
    final dateLabel = Formatters.dateLong(appointment.startAt);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cancelar turno?'),
        content: Text(
          'Se cancelará "$serviceTitle" del $dateLabel. Esta acción no se puede deshacer.',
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
    await _changeStatus(
      vm,
      appointment,
      AppointmentStatus.cancelled,
      'Turno cancelado.',
    );
  }

  Future<void> _openContact(Future<bool> Function() launcher) async {
    var opened = false;
    try {
      opened = await launcher();
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir la aplicación.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StaffAgendaViewModel>();
    final items = switch (_selectedTab) {
      _AgendaTab.today => vm.today,
      _AgendaTab.upcoming => vm.upcoming,
      _AgendaTab.history => vm.history,
    };

    final effectiveStatus = switch (vm.status) {
      ViewStatus.idle || ViewStatus.loading => ViewStatus.loading,
      ViewStatus.error => ViewStatus.error,
      ViewStatus.empty || ViewStatus.data =>
        items.isEmpty ? ViewStatus.empty : ViewStatus.data,
    };

    final (emptyMessage, emptyIcon) = switch (_selectedTab) {
      _AgendaTab.today => (
          'No tienes turnos programados para hoy.',
          Icons.event_available_outlined,
        ),
      _AgendaTab.upcoming => (
          'No tienes turnos próximos.',
          Icons.upcoming_outlined,
        ),
      _AgendaTab.history => (
          'Aún no tienes historial de turnos.',
          Icons.history_outlined,
        ),
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi agenda'),
        actions: [
          IconButton(
            tooltip: 'Actualizar agenda',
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
                child: SegmentedButton<_AgendaTab>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    minimumSize: WidgetStatePropertyAll(
                      Size.fromHeight(AppSpacing.minTap),
                    ),
                  ),
                  segments: const [
                    ButtonSegment<_AgendaTab>(
                      value: _AgendaTab.today,
                      label: Text('Hoy'),
                    ),
                    ButtonSegment<_AgendaTab>(
                      value: _AgendaTab.upcoming,
                      label: Text('Próximos'),
                    ),
                    ButtonSegment<_AgendaTab>(
                      value: _AgendaTab.history,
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
                              final phone = item.clientPhone?.trim();
                              final hasPhone = phone != null && phone.isNotEmpty;
                              return StaffAppointmentCard(
                                appointment: item,
                                isUpdating: vm.updatingId == item.id,
                                onConfirm: item.canConfirm
                                    ? () => _changeStatus(
                                          vm,
                                          item,
                                          AppointmentStatus.confirmed,
                                          'Turno confirmado.',
                                        )
                                    : null,
                                onComplete: item.canComplete
                                    ? () => _changeStatus(
                                          vm,
                                          item,
                                          AppointmentStatus.completed,
                                          'Turno marcado como completado.',
                                        )
                                    : null,
                                onCancel: item.canCancel
                                    ? () => _confirmCancel(vm, item)
                                    : null,
                                onWhatsApp: hasPhone
                                    ? () => _openContact(
                                          () => Launchers.whatsapp(
                                            phone,
                                            message:
                                                'Hola ${item.clientName ?? ''}, te escribo sobre tu turno de ${item.serviceName ?? 'servicio'}.',
                                          ),
                                        )
                                    : null,
                                onCall: hasPhone
                                    ? () =>
                                        _openContact(() => Launchers.call(phone))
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
