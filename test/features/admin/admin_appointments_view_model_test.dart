import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_appointment.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_specialist.dart';
import 'package:vitrina_app/features/admin/domain/repositories/admin_repository.dart';
import 'package:vitrina_app/features/admin/presentation/viewmodels/admin_appointments_view_model.dart';
import 'package:vitrina_app/features/appointments/domain/entities/appointment.dart';

class _MockAdminRepository extends Mock implements AdminRepository {}

AdminAppointment _appt(
  String id, {
  required String specialistId,
  required AppointmentStatus status,
}) =>
    AdminAppointment(
      id: id,
      specialistId: specialistId,
      specialistName: 'Especialista $specialistId',
      serviceId: 'svc-1',
      serviceName: 'Servicio 1',
      clientName: 'Cliente',
      startAt: DateTime(2026, 6, 10, 10, 0),
      endAt: DateTime(2026, 6, 10, 11, 0),
      status: status,
      price: 30,
    );

void main() {
  late _MockAdminRepository repo;

  setUp(() {
    repo = _MockAdminRepository();
  });

  test('filtra por estado y por especialista correctamente', () async {
    when(() => repo.getAllAppointments()).thenAnswer(
      (_) async => [
        _appt('a1', specialistId: 'sp1', status: AppointmentStatus.pending),
        _appt('a2', specialistId: 'sp1', status: AppointmentStatus.confirmed),
        _appt('a3', specialistId: 'sp2', status: AppointmentStatus.completed),
      ],
    );
    when(() => repo.getAllSpecialists()).thenAnswer(
      (_) async => const [
        AdminSpecialist(
          id: 'sp1',
          organizationId: 'org-1',
          displayName: 'Uno',
          isActive: true,
        ),
        AdminSpecialist(
          id: 'sp2',
          organizationId: 'org-1',
          displayName: 'Dos',
          isActive: true,
        ),
      ],
    );

    final vm = AdminAppointmentsViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.status, ViewStatus.data);
    expect(vm.filtered.length, 3);

    vm.setStatusFilter(AppointmentStatus.confirmed);
    expect(vm.filtered.map((a) => a.id), ['a2']);

    vm.setStatusFilter(null);
    vm.setSpecialistFilter('sp1');
    expect(vm.filtered.map((a) => a.id), ['a1', 'a2']);

    vm.setStatusFilter(AppointmentStatus.pending);
    expect(vm.filtered.map((a) => a.id), ['a1']);
  });

  test('updateStatus actualiza turno y expone error sin corromper lista ante fallo',
      () async {
    final pending =
        _appt('a1', specialistId: 'sp1', status: AppointmentStatus.pending);
    final confirmed =
        _appt('a1', specialistId: 'sp1', status: AppointmentStatus.confirmed);

    when(() => repo.getAllAppointments()).thenAnswer((_) async => [pending]);
    when(() => repo.getAllSpecialists()).thenAnswer((_) async => []);
    when(() => repo.setAppointmentStatus('a1', AppointmentStatus.confirmed))
        .thenAnswer((_) async => confirmed);

    final vm = AdminAppointmentsViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(await vm.updateStatus('a1', AppointmentStatus.confirmed), isTrue);
    expect(vm.appointments.single.status, AppointmentStatus.confirmed);

    when(() => repo.setAppointmentStatus('a1', AppointmentStatus.pending))
        .thenThrow(const AppException(
      AppErrorType.validation,
      'Transición de estado no permitida',
    ));

    expect(await vm.updateStatus('a1', AppointmentStatus.pending), isFalse);
    expect(vm.actionError, 'Transición de estado no permitida');
    expect(vm.appointments.single.status, AppointmentStatus.confirmed);
    expect(vm.updatingId, isNull);
  });
}
