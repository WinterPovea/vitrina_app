import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/async_state_view.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/service_card.dart';
import '../../../services/domain/repositories/service_repository.dart';
import '../../domain/repositories/appointment_repository.dart';
import '../../domain/usecases/book_appointment_use_case.dart';
import '../viewmodels/booking_view_model.dart';
import '../widgets/booking_date_strip.dart';
import '../widgets/booking_slot_grid.dart';
import '../widgets/booking_summary_bar.dart';

class BookingPage extends StatelessWidget {
  const BookingPage({
    super.key,
    required this.specialistId,
    this.serviceId,
  });

  final String specialistId;
  final String? serviceId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<BookingViewModel>(
      create: (c) => BookingViewModel(
        serviceRepository: c.read<ServiceRepository>(),
        appointmentRepository: c.read<AppointmentRepository>(),
        bookAppointmentUseCase: c.read<BookAppointmentUseCase>(),
        specialistId: specialistId,
        preselectedServiceId: serviceId,
      )..load(),
      child: const _BookingView(),
    );
  }
}

class _BookingView extends StatefulWidget {
  const _BookingView();

  @override
  State<_BookingView> createState() => _BookingViewState();
}

class _BookingViewState extends State<_BookingView> {
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleConfirm(BookingViewModel vm) async {
    final appt = await vm.confirm(notes: _notesController.text);
    if (!mounted) return;

    if (appt != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Turno reservado')),
      );
      context.go(AppRoutes.appointmentsRefreshed());
    } else if (vm.submitError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(vm.submitError!.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reservar turno'),
      ),
      bottomNavigationBar: BookingSummaryBar(
        service: vm.selectedService,
        slot: vm.selectedSlot,
        isSubmitting: vm.isSubmitting,
        canSubmit: vm.canSubmit,
        onConfirm: () => _handleConfirm(vm),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: AsyncStateView(
            status: vm.status,
            errorMessage: vm.errorMessage,
            canRetry: vm.canRetry,
            onRetry: vm.load,
            emptyMessage: 'Este especialista aún no ofrece servicios.',
            emptyIcon: Icons.design_services_outlined,
            dataBuilder: (_) => ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.xl,
              ),
              children: [
                const SectionHeader(title: '1. Servicio'),
                const SizedBox(height: AppSpacing.md),
                for (var i = 0; i < vm.services.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  ServiceCard(
                    service: vm.services[i],
                    selected: vm.selectedService?.id == vm.services[i].id,
                    onSelect: () => vm.selectService(vm.services[i]),
                  ),
                ],
                if (vm.selectedService != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const SectionHeader(title: '2. Fecha'),
                  const SizedBox(height: AppSpacing.md),
                  BookingDateStrip(
                    dates: vm.days,
                    selectedDate: vm.selectedDate,
                    onSelectDate: vm.selectDate,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const SectionHeader(title: '3. Hora'),
                  const SizedBox(height: AppSpacing.md),
                  BookingSlotGrid(
                    status: vm.slotsStatus,
                    slots: vm.slots,
                    selectedSlot: vm.selectedSlot,
                    onSelectSlot: vm.selectSlot,
                    errorMessage: vm.slotsErrorMessage,
                    canRetry: vm.canRetrySlots,
                    onRetry: vm.retrySlots,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const SectionHeader(title: '4. Notas (opcional)'),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Indicaciones adicionales para tu turno',
                    controller: _notesController,
                    maxLines: 3,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) {
                      if (vm.canSubmit) {
                        _handleConfirm(vm);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _notesController,
                    builder: (_, value, __) {
                      final count = value.text.trim().length;
                      final exceeded = count > BookAppointmentUseCase.maxNotesLength;
                      return Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '$count/${BookAppointmentUseCase.maxNotesLength}',
                          style: textTheme.bodySmall?.copyWith(
                            color: exceeded
                                ? scheme.error
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
