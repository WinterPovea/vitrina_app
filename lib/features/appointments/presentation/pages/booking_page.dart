import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/async_state_view.dart';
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
      create: (context) => BookingViewModel(
        serviceRepository: context.read<ServiceRepository>(),
        appointmentRepository: context.read<AppointmentRepository>(),
        bookAppointmentUseCase: context.read<BookAppointmentUseCase>(),
        specialistId: specialistId,
        initialServiceId: serviceId,
      )..loadInitial(),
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
    vm.updateNotes(_notesController.text);
    final errorMessage = await vm.submitBooking();
    if (!mounted) return;

    if (errorMessage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Turno reservado con éxito.')),
      );
      Navigator.of(context).pushReplacementNamed(AppRoutes.appointmentsRefreshed());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BookingViewModel>();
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
      body: AsyncStateView(
        status: vm.status,
        errorMessage: vm.errorMessage,
        canRetry: vm.canRetry,
        onRetry: vm.loadInitial,
        emptyMessage: 'Este especialista no tiene servicios disponibles por ahora.',
        emptyIcon: Icons.content_cut_outlined,
        dataBuilder: (_) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text('Elige un servicio', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            ...vm.services.map(
              (service) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ServiceCard(
                  service: service,
                  selected: vm.selectedService?.id == service.id,
                  onSelect: () => vm.selectService(service),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Selecciona fecha', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            BookingDateStrip(
              dates: vm.availableDates,
              selectedDate: vm.selectedDate,
              onSelectDate: vm.selectDate,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Horarios disponibles', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            BookingSlotGrid(
              status: vm.slotsStatus,
              slots: vm.slots,
              selectedSlot: vm.selectedSlot,
              onSelectSlot: vm.selectSlot,
              errorMessage: vm.slotsErrorMessage,
              canRetry: vm.canRetrySlots,
              onRetry: vm.retrySlots,
              hasSelectedService: vm.selectedService != null,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Notas adicionales (opcional)',
              controller: _notesController,
              maxLines: 3,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) {
                if (vm.canSubmit) {
                  _handleConfirm(vm);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}