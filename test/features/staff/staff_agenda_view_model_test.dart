import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/appointments/domain/entities/appointment.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_appointment.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_profile.dart';
import 'package:vitrina_app/features/staff/domain/repositories/staff_repository.dart';
import 'package:vitrina_app/features/staff/presentation/viewmodels/staff_agenda_view_model.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

const _spec = StaffProfile(
  id: 'spec-1',
  organizationId: 'org-1',
  profileId: 'u-1',
  displayName: 'Especialista Uno',
  isActive: true,
);

StaffAppointment _appt(
  String id, {
  required DateTime startAt,
  required AppointmentStatus status,
  String clientName = 'Cliente Uno',
  String? clientPhone = '0999999999',
}) =>
    StaffAppointment(
      id: id,
      specialistId: 'spec-1',
      serviceId: 'svc-1',
      startAt: startAt,
      endAt: startAt.add(const Duration(hours: 1)),
      status: status,
      price: 30,
      serviceName: 'Servicio 1',
      clientName: clientName,
      clientPhone: clientPhone,
    );

void main() {
  late _MockStaffRepository repo;
  final fixedNow = DateTime(2026, 6, 10, 11, 0);

  setUp(() {
    repo = _MockStaffRepository();
  });

  test('clasifica turnos en hoy, próximos e historial correctamente', () async {
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getAgenda('spec-1')).thenAnswer(
      (_) async => [
        _appt('today-late',
            startAt: DateTime(2026, 6, 10, 16, 0),
            status: AppointmentStatus.confirmed),
        _appt('today-early',
            startAt: DateTime(2026, 6, 10, 9, 0),
            status: AppointmentStatus.pending),
        _appt('today-done',
            startAt: DateTime(2026, 6, 10, 10, 0),
            status: AppointmentStatus.completed),
        _appt('tomorrow',
            startAt: DateTime(2026, 6, 11, 10, 0),
            status: AppointmentStatus.pending),
        _appt('yesterday',
            startAt: DateTime(2026, 6, 9, 15, 0),
            status: AppointmentStatus.confirmed),
      ],
    );

    final vm = StaffAgendaViewModel(repo, now: () => fixedNow);
    addTearDown(vm.dispose);

    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.today.map((a) => a.id), ['today-early', 'today-late']);
    expect(vm.upcoming.map((a) => a.id), ['tomorrow']);
    expect(vm.history.map((a) => a.id), ['today-done', 'yesterday']);
  });

  test('estado vacío cuando no hay turnos', () async {
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getAgenda('spec-1')).thenAnswer((_) async => []);

    final vm = StaffAgendaViewModel(repo, now: () => fixedNow);
    addTearDown(vm.dispose);

    await vm.load();

    expect(vm.status, ViewStatus.empty);
    expect(vm.today, isEmpty);
    expect(vm.upcoming, isEmpty);
    expect(vm.history, isEmpty);
  });

  test('cuenta no vinculada muestra notFound con canRetry false', () async {
    when(() => repo.getMySpecialist()).thenThrow(
      const AppException(
        AppErrorType.notFound,
        'Tu cuenta aún no está vinculada a un perfil de especialista. Contacta al administrador.',
      ),
    );

    final vm = StaffAgendaViewModel(repo, now: () => fixedNow);
    addTearDown(vm.dispose);

    await vm.load();

    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isFalse);
    expect(vm.errorMessage, contains('no está vinculada'));
  });

  test('error de red permite reintentar y recarga correctamente', () async {
    when(() => repo.getMySpecialist()).thenThrow(
      const AppException(AppErrorType.network, 'Sin conexión.'),
    );

    final vm = StaffAgendaViewModel(repo, now: () => fixedNow);
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);

    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getAgenda('spec-1')).thenAnswer(
      (_) async => [
        _appt('a1',
            startAt: DateTime(2026, 6, 10, 14, 0),
            status: AppointmentStatus.pending),
      ],
    );

    await vm.load();
    expect(vm.status, ViewStatus.data);
    expect(vm.today.length, 1);
  });

  test('updateStatus confirma, completa y mueve a historial', () async {
    final pending = _appt('a1',
        startAt: DateTime(2026, 6, 10, 14, 0),
        status: AppointmentStatus.pending);
    final confirmed = _appt('a1',
        startAt: DateTime(2026, 6, 10, 14, 0),
        status: AppointmentStatus.confirmed);
    final completed = _appt('a1',
        startAt: DateTime(2026, 6, 10, 14, 0),
        status: AppointmentStatus.completed);

    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getAgenda('spec-1')).thenAnswer((_) async => [pending]);
    when(() => repo.setAppointmentStatus('a1', AppointmentStatus.confirmed))
        .thenAnswer((_) async => confirmed);
    when(() => repo.setAppointmentStatus('a1', AppointmentStatus.completed))
        .thenAnswer((_) async => completed);

    final vm = StaffAgendaViewModel(repo, now: () => fixedNow);
    addTearDown(vm.dispose);

    await vm.load();
    expect(await vm.updateStatus('a1', AppointmentStatus.confirmed), isTrue);
    expect(vm.today.single.status, AppointmentStatus.confirmed);

    expect(await vm.updateStatus('a1', AppointmentStatus.completed), isTrue);
    expect(vm.today, isEmpty);
    expect(vm.history.single.status, AppointmentStatus.completed);
    expect(vm.updatingId, isNull);
  });

  test('updateStatus con error de BD o red expone actionError sin corromper estado',
      () async {
    final pending = _appt('a1',
        startAt: DateTime(2026, 6, 10, 14, 0),
        status: AppointmentStatus.pending);

    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getAgenda('spec-1')).thenAnswer((_) async => [pending]);
    when(() => repo.setAppointmentStatus('a1', AppointmentStatus.completed))
        .thenThrow(const AppException(
      AppErrorType.validation,
      'Transición de estado no permitida',
    ));

    final vm = StaffAgendaViewModel(repo, now: () => fixedNow);
    addTearDown(vm.dispose);

    await vm.load();
    final ok = await vm.updateStatus('a1', AppointmentStatus.completed);

    expect(ok, isFalse);
    expect(vm.actionError, 'Transición de estado no permitida');
    expect(vm.today.single.status, AppointmentStatus.pending);
    expect(vm.updatingId, isNull);
  });
}
