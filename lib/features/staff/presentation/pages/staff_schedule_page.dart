import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/base_view_model.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../domain/entities/schedule_entry.dart';
import '../../domain/repositories/staff_repository.dart';
import '../viewmodels/staff_schedule_view_model.dart';

class StaffSchedulePage extends StatelessWidget {
  const StaffSchedulePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => StaffScheduleViewModel(c.read<StaffRepository>())..load(),
      child: const _StaffScheduleView(),
    );
  }
}

class _StaffScheduleView extends StatefulWidget {
  const _StaffScheduleView();

  @override
  State<_StaffScheduleView> createState() => _StaffScheduleViewState();
}

class _StaffScheduleViewState extends State<_StaffScheduleView> {
  static String _formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _openAddDialog(StaffScheduleViewModel vm) async {
    var selectedWeekday = 1;
    var start = const TimeOfDay(hour: 9, minute: 0);
    var end = const TimeOfDay(hour: 18, minute: 0);
    String? localError;

    final result = await showDialog<_ScheduleFormResult>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Agregar rango horario'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                initialValue: selectedWeekday,
                decoration: const InputDecoration(labelText: 'Día de la semana'),
                items: [
                  for (var d = 1; d <= 7; d++)
                    DropdownMenuItem(
                      value: d,
                      child: Text(ScheduleEntry.weekdayLabel(d)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setDialogState(() {
                      selectedWeekday = value;
                      localError = null;
                    });
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.minTap),
                ),
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: start,
                  );
                  if (picked != null) {
                    setDialogState(() {
                      start = picked;
                      localError = null;
                    });
                  }
                },
                icon: const Icon(Icons.schedule_outlined, size: 18),
                label: Text('Inicio: ${_formatTimeOfDay(start)}'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSpacing.minTap),
                ),
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: ctx,
                    initialTime: end,
                  );
                  if (picked != null) {
                    setDialogState(() {
                      end = picked;
                      localError = null;
                    });
                  }
                },
                icon: const Icon(Icons.schedule_rounded, size: 18),
                label: Text('Fin: ${_formatTimeOfDay(end)}'),
              ),
              if (localError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  localError!,
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        color: Theme.of(ctx).colorScheme.error,
                      ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final startMins = start.hour * 60 + start.minute;
                final endMins = end.hour * 60 + end.minute;
                if (endMins <= startMins) {
                  setDialogState(() {
                    localError =
                        'La hora de fin debe ser posterior a la hora de inicio.';
                  });
                  return;
                }
                Navigator.of(dialogContext).pop(
                  _ScheduleFormResult(
                    weekday: selectedWeekday,
                    startTime: _formatTimeOfDay(start),
                    endTime: _formatTimeOfDay(end),
                  ),
                );
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );

    if (result == null || !mounted) return;

    final ok = await vm.addEntry(
      weekday: result.weekday,
      startTime: result.startTime,
      endTime: result.endTime,
    );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rango horario agregado.')),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  Future<void> _confirmDelete(
    StaffScheduleViewModel vm,
    ScheduleEntry entry,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Eliminar rango horario?'),
        content: Text(
          'Se eliminará el rango ${entry.startTime} – ${entry.endTime} de ${ScheduleEntry.weekdayLabel(entry.weekday)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final ok = await vm.deleteEntry(entry.id);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rango horario eliminado.')),
      );
    } else if (vm.actionError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.actionError!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<StaffScheduleViewModel>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final grouped = vm.entriesByWeekday;
    final activeDays = grouped.keys.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi horario'),
        actions: [
          IconButton(
            tooltip: 'Actualizar horario',
            onPressed: vm.status == ViewStatus.loading ? null : vm.load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: vm.specialist == null
          ? null
          : FloatingActionButton.extended(
              onPressed: vm.isSaving ? null : () => _openAddDialog(vm),
              icon: const Icon(Icons.add),
              label: const Text('Agregar rango'),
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
                              'Aún no has configurado tu horario semanal.',
                          emptyIcon: Icons.schedule_outlined,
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
                        'Aún no has configurado tu horario semanal.',
                    emptyIcon: Icons.schedule_outlined,
                    dataBuilder: (_) => ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        AppSpacing.md,
                        AppSpacing.screen,
                        96,
                      ),
                      itemCount: activeDays.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (_, index) {
                        final weekday = activeDays[index];
                        final dayEntries = grouped[weekday]!;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  ScheduleEntry.weekdayLabel(weekday),
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                for (final entry in dayEntries)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(
                                      Icons.access_time_rounded,
                                      color: scheme.primary,
                                    ),
                                    title: Text(
                                      '${entry.startTime} – ${entry.endTime}',
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    trailing: vm.deletingId == entry.id
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : IconButton(
                                            tooltip: 'Eliminar rango',
                                            icon: Icon(
                                              Icons.delete_outline,
                                              color: scheme.error,
                                            ),
                                            onPressed: () =>
                                                _confirmDelete(vm, entry),
                                          ),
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

class _ScheduleFormResult {
  const _ScheduleFormResult({
    required this.weekday,
    required this.startTime,
    required this.endTime,
  });

  final int weekday;
  final String startTime;
  final String endTime;
}
