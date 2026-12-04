import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_choice_chip.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../../appointments/presentation/widgets/appointment_status_chip.dart';
import '../../domain/entities/admin_appointment.dart';
import '../../domain/repositories/admin_repository.dart';
import '../viewmodels/admin_appointments_view_model.dart';

class AdminAppointmentsPage extends StatelessWidget {
  const AdminAppointmentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) =>
          AdminAppointmentsViewModel(c.read<AdminRepository>())..load(),
      child: const _AdminAppointmentsView(),
    );
  }
}

class _AdminAppointmentsView extends StatefulWidget {
  const _AdminAppointmentsView();

  @override
  State<_AdminAppointmentsView> createState() => _AdminAppointmentsViewState();
}

class _AdminAppointmentsViewState extends State<_AdminAppointmentsView> {
  Future<void> _changeStatus(
    AdminAppointmentsViewModel vm,
    AdminAppointment appointment,
    AppointmentStatus target,
    String successMessage,
  ) async {
    final ok = await vm.updateStatus(appointment.id, target);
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
    AdminAppointmentsViewModel vm,
    AdminAppointment appointment,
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminAppointmentsViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = vm.filtered;

    final effectiveStatus = switch (vm.status) {
      ViewStatus.idle || ViewStatus.loading => ViewStatus.loading,
      ViewStatus.error => ViewStatus.error,
      ViewStatus.empty || ViewStatus.data =>
        items.isEmpty ? ViewStatus.empty : ViewStatus.data,
    };

    final validSpecialistIds = vm.specialists.map((s) => s.id).toSet();
    final specialistValue = (vm.selectedSpecialistId != null &&
            validSpecialistIds.contains(vm.selectedSpecialistId))
        ? vm.selectedSpecialistId
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Turnos de la organización'),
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
              SizedBox(
                height: AppSpacing.minTap + AppSpacing.sm,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screen,
                  ),
                  children: [
                    _statusChip(
                      label: 'Todos',
                      selected: vm.selectedStatus == null,
                      onTap: () => vm.setStatusFilter(null),
                    ),
                    _statusChip(
                      label: 'Pendiente',
                      selected: vm.selectedStatus == AppointmentStatus.pending,
                      onTap: () => vm.setStatusFilter(AppointmentStatus.pending),
                    ),
                    _statusChip(
                      label: 'Confirmado',
                      selected:
                          vm.selectedStatus == AppointmentStatus.confirmed,
                      onTap: () =>
                          vm.setStatusFilter(AppointmentStatus.confirmed),
                    ),
                    _statusChip(
                      label: 'Completado',
                      selected:
                          vm.selectedStatus == AppointmentStatus.completed,
                      onTap: () =>
                          vm.setStatusFilter(AppointmentStatus.completed),
                    ),
                    _statusChip(
                      label: 'Cancelado',
                      selected:
                          vm.selectedStatus == AppointmentStatus.cancelled,
                      onTap: () =>
                          vm.setStatusFilter(AppointmentStatus.cancelled),
                    ),
                  ],
                ),
              ),
              if (vm.specialists.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.xs,
                    AppSpacing.screen,
                    AppSpacing.sm,
                  ),
                  child: DropdownButtonFormField<String?>(
                    initialValue: specialistValue,
                    decoration: const InputDecoration(
                      labelText: 'Filtrar por especialista',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Todos los especialistas'),
                      ),
                      for (final s in vm.specialists)
                        DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text(s.displayName),
                        ),
                    ],
                    onChanged: vm.setSpecialistFilter,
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
                                emptyMessage:
                                    'No hay turnos que coincidan con el filtro.',
                                emptyIcon: Icons.event_note_outlined,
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
                          emptyMessage:
                              'No hay turnos que coincidan con el filtro.',
                          emptyIcon: Icons.event_note_outlined,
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
                              final isUpdating = vm.updatingId == item.id;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Wrap(
                                        spacing: AppSpacing.sm,
                                        runSpacing: AppSpacing.xs,
                                        alignment:
                                            WrapAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              minWidth: 150,
                                            ),
                                            child: Text(
                                              item.serviceName ??
                                                  'Servicio reservado',
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                          ),
                                          AppointmentStatusChip(
                                            status: item.status,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        'Especialista: ${item.specialistName ?? 'Sin asignar'}',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Cliente: ${item.clientName ?? 'Sin nombre'}'
                                        '${item.clientPhone != null && item.clientPhone!.trim().isNotEmpty ? ' · ${item.clientPhone!.trim()}' : ''}',
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              Formatters.dateLong(item.startAt),
                                              style: theme.textTheme.bodyMedium,
                                            ),
                                          ),
                                          if (item.price != null)
                                            Text(
                                              Formatters.price(item.price!),
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                color: scheme.primary,
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (item.canConfirm ||
                                          item.canComplete ||
                                          item.canCancel) ...[
                                        const SizedBox(height: AppSpacing.md),
                                        Wrap(
                                          spacing: AppSpacing.sm,
                                          runSpacing: AppSpacing.sm,
                                          alignment: WrapAlignment.end,
                                          children: [
                                            if (item.canCancel)
                                              OutlinedButton.icon(
                                                onPressed: isUpdating
                                                    ? null
                                                    : () => _confirmCancel(
                                                          vm,
                                                          item,
                                                        ),
                                                style: OutlinedButton.styleFrom(
                                                  minimumSize: const Size(
                                                    0,
                                                    AppSpacing.minTap,
                                                  ),
                                                  foregroundColor: scheme.error,
                                                  side: BorderSide(
                                                    color: scheme.error
                                                        .withAlpha(110),
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.close_rounded,
                                                  size: 18,
                                                ),
                                                label: const Text('Cancelar'),
                                              ),
                                            if (item.canConfirm)
                                              FilledButton.icon(
                                                onPressed: isUpdating
                                                    ? null
                                                    : () => _changeStatus(
                                                          vm,
                                                          item,
                                                          AppointmentStatus
                                                              .confirmed,
                                                          'Turno confirmado.',
                                                        ),
                                                style: FilledButton.styleFrom(
                                                  minimumSize: const Size(
                                                    0,
                                                    AppSpacing.minTap,
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.check_rounded,
                                                  size: 18,
                                                ),
                                                label: const Text('Confirmar'),
                                              ),
                                            if (item.canComplete)
                                              FilledButton.icon(
                                                onPressed: isUpdating
                                                    ? null
                                                    : () => _changeStatus(
                                                          vm,
                                                          item,
                                                          AppointmentStatus
                                                              .completed,
                                                          'Turno completado.',
                                                        ),
                                                style: FilledButton.styleFrom(
                                                  minimumSize: const Size(
                                                    0,
                                                    AppSpacing.minTap,
                                                  ),
                                                ),
                                                icon: const Icon(
                                                  Icons.task_alt_rounded,
                                                  size: 18,
                                                ),
                                                label: const Text('Completar'),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Center(
        child: AppChoiceChip(
          label: label,
          selected: selected,
          onSelected: (_) => onTap(),
        ),
      ),
    );
  }
}
