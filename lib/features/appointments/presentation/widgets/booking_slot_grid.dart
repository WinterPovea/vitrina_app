import 'package:flutter/material.dart';

import '../../../../core/state/base_view_model.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/time_slot_chip.dart';
import '../../domain/entities/appointment.dart';

class BookingSlotGrid extends StatelessWidget {
  const BookingSlotGrid({
    super.key,
    required this.status,
    required this.slots,
    required this.selectedSlot,
    required this.onSelectSlot,
    this.errorMessage,
    this.canRetry = true,
    this.onRetry,
  });

  final ViewStatus status;
  final List<TimeSlot> slots;
  final TimeSlot? selectedSlot;
  final ValueChanged<TimeSlot> onSelectSlot;
  final String? errorMessage;
  final bool canRetry;
  final VoidCallback? onRetry;

  bool _isSameSlot(TimeSlot a, TimeSlot b) => a.start == b.start;

  @override
  Widget build(BuildContext context) {
    return AsyncStateView(
      status: status,
      errorMessage: errorMessage,
      canRetry: canRetry,
      onRetry: onRetry,
      emptyMessage: 'No hay horarios libres este día. Prueba con otra fecha.',
      emptyIcon: Icons.event_busy_outlined,
      dataBuilder: (_) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: slots.map((slot) {
          final isSelected =
              selectedSlot != null && _isSameSlot(selectedSlot!, slot);
          return TimeSlotChip(
                            label: Formatters.time(slot.start),
                            selected: isSelected,
                            onTap: () => onSelectSlot(slot),
                          );
        }).toList(),
      ),
    );
  }
}
