import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/appointments/domain/entities/appointment.dart';
import 'package:vitrina_app/features/appointments/domain/repositories/appointment_repository.dart';
import 'package:vitrina_app/features/appointments/presentation/viewmodels/appointments_view_model.dart';

class MockAppointmentRepository extends Mock implements AppointmentRepository {}

void main() {
  late MockAppointmentRepository repo;
  final fixedNow = DateTime(2026, 7, 10, 12, 0);

  Appointment makeAppointment({
    required String id,
    required DateTime startAt,
    required DateTime endAt,
    required AppointmentStatus status,
  }) {
    return Appointment(
      id: id,
      specialistId: 'spec-1',
      serviceId: 'svc-1',
      startAt: startAt,
      endAt: endAt,
      status: status,
      price: 40.0,
      specialistName: 'Especialista Demo',
      serviceName: 'Servicio Demo',
    );
  }

  setUp(() {
    repo = MockAppointmentRepository();
  });

  test('separa upcoming (ascendente) e history (descendente) usando reloj fijo', () async {
    final upcomingLater = makeAppointment(
      id: 'u-later',
      startAt: DateTime(2026, 7, 12, 15, 0),
      endAt: DateTime(2026, 7, 12, 16, 0),
      status: AppointmentStatus.confirmed,
    );
    final upcomingSooner = makeAppointment(
      id: 'u-sooner',
      startAt: DateTime(2026, 7, 11, 9, 0),
      endAt: DateTime(2026, 7, 11, 10, 0),
      status: AppointmentStatus.pending,
    );
    final inProgress = makeAppointment(
      id: 'u-in-progress',
      startAt: DateTime(2026, 7, 10, 11, 30),
      endAt: DateTime(2026, 7, 10, 12, 30),
      status: AppointmentStatus.confirmed,
    );
    final pastPending = makeAppointment(
      id: 'h-past-active',
      startAt: DateTime(2026, 7, 9, 10, 0),
      endAt: DateTime(2026, 7, 9, 11, 0),
      status: AppointmentStatus.pending,
    );
    final completedRecent = makeAppointment(
      id: 'h-completed',
      startAt: DateTime(2026, 7, 10, 9, 0),
      endAt: DateTime(2026, 7, 10, 10, 0),
      status: AppointmentStatus.completed,
    );
    final cancelledFuture = makeAppointment(
      id: 'h-cancelled',
      startAt: DateTime(2026, 7, 15, 10, 0),
      endAt: DateTime(2026, 7, 15, 11, 0),
      status: AppointmentStatus.cancelled,
    );

    when(() => repo.getMyAppointments()).thenAnswer(
      (_) async => [
        upcomingLater,
        pastPending,
        upcomingSooner,
        completedRecent,
        cancelledFuture,
        inProgress,
      ],
    );

    final vm = AppointmentsViewModel(repo, now: () => fixedNow);
    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(
      vm.upcoming.map((a) => a.id).toList(),
      ['u-in-progress', 'u-sooner', 'u-later'],
    );
    expect(
      vm.history.map((a) => a.id).toList(),
      ['h-cancelled', 'h-completed', 'h-past-active'],
    );

    // canCancel solo permite turnos activos cuyo startAt sea futuro
    expect(vm.canCancel(upcomingSooner), isTrue);
    expect(vm.canCancel(inProgress), isFalse);
    expect(vm.canCancel(cancelledFuture), isFalse);
    expect(vm.canCancel(completedRecent), isFalse);
  });

  test('estado vacío cuando el usuario no tiene turnos', () async {
    when(() => repo.getMyAppointments()).thenAnswer((_) async => const []);

    final vm = AppointmentsViewModel(repo, now: () => fixedNow);
    await vm.load();

    expect(vm.status, ViewStatus.empty);
    expect(vm.upcoming, isEmpty);
    expect(vm.history, isEmpty);
  });

  test('error de red permite reintentar y se recupera al recargar', () async {
    when(() => repo.getMyAppointments()).thenThrow(
      const AppException(AppErrorType.network, 'Sin conexión.'),
    );

    final vm = AppointmentsViewModel(repo, now: () => fixedNow);
    await vm.load();

    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);
    expect(vm.errorMessage, 'Sin conexión.');

    final appt = makeAppointment(
      id: 'a-1',
      startAt: DateTime(2026, 7, 11, 10, 0),
      endAt: DateTime(2026, 7, 11, 11, 0),
      status: AppointmentStatus.pending,
    );
    when(() => repo.getMyAppointments()).thenAnswer((_) async => [appt]);

    await vm.load();
    expect(vm.status, ViewStatus.data);
    expect(vm.upcoming.length, 1);
  });

  test('cancel exitoso recarga, verifica estado cancelled, pasa a historial y limpia cancelingId', () async {
    final activeAppt = makeAppointment(
      id: 'a-cancel',
      startAt: DateTime(2026, 7, 12, 10, 0),
      endAt: DateTime(2026, 7, 12, 11, 0),
      status: AppointmentStatus.pending,
    );
    final cancelledAppt = makeAppointment(
      id: 'a-cancel',
      startAt: DateTime(2026, 7, 12, 10, 0),
      endAt: DateTime(2026, 7, 12, 11, 0),
      status: AppointmentStatus.cancelled,
    );

    var loadCalls = 0;
    when(() => repo.getMyAppointments()).thenAnswer((_) async {
      loadCalls++;
      return loadCalls == 1 ? [activeAppt] : [cancelledAppt];
    });
    when(() => repo.cancel('a-cancel')).thenAnswer((_) async {});

    final vm = AppointmentsViewModel(repo, now: () => fixedNow);
    await vm.load();
    expect(vm.upcoming.length, 1);

    final ok = await vm.cancel('a-cancel');

    expect(ok, isTrue);
    expect(vm.actionError, isNull);
    expect(vm.cancelingId, isNull);
    expect(vm.upcoming, isEmpty);
    expect(vm.history.single.status, AppointmentStatus.cancelled);
    verify(() => repo.cancel('a-cancel')).called(1);
    expect(loadCalls, 2);
  });

  test('cancel que no surte efecto por RLS (sigue activo tras recargar) expone actionError', () async {
    final stillActive = makeAppointment(
      id: 'a-rls',
      startAt: DateTime(2026, 7, 12, 10, 0),
      endAt: DateTime(2026, 7, 12, 11, 0),
      status: AppointmentStatus.pending,
    );

    when(() => repo.getMyAppointments()).thenAnswer((_) async => [stillActive]);
    when(() => repo.cancel('a-rls')).thenAnswer((_) async {});

    final vm = AppointmentsViewModel(repo, now: () => fixedNow);
    await vm.load();

    final ok = await vm.cancel('a-rls');

    expect(ok, isFalse);
    expect(vm.actionError, 'No se pudo cancelar el turno.');
    expect(vm.cancelingId, isNull);
    expect(vm.upcoming.single.status, AppointmentStatus.pending);
  });

  test('cancel con fallo de red conserva el turno activo, expone mensaje y limpia cancelingId', () async {
    final activeAppt = makeAppointment(
      id: 'a-net',
      startAt: DateTime(2026, 7, 12, 10, 0),
      endAt: DateTime(2026, 7, 12, 11, 0),
      status: AppointmentStatus.confirmed,
    );

    when(() => repo.getMyAppointments()).thenAnswer((_) async => [activeAppt]);
    when(() => repo.cancel('a-net')).thenThrow(
      const AppException(AppErrorType.network, 'Sin conexión. Revisa tu internet e inténtalo de nuevo.'),
    );

    final vm = AppointmentsViewModel(repo, now: () => fixedNow);
    await vm.load();

    final ok = await vm.cancel('a-net');

    expect(ok, isFalse);
    expect(vm.actionError, contains('Sin conexión'));
    expect(vm.cancelingId, isNull);
    expect(vm.upcoming.single.id, 'a-net');

    vm.clearActionError();
    expect(vm.actionError, isNull);
  });
}
