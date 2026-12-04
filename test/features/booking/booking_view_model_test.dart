import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/appointments/domain/entities/appointment.dart';
import 'package:vitrina_app/features/appointments/domain/repositories/appointment_repository.dart';
import 'package:vitrina_app/features/appointments/domain/usecases/book_appointment_use_case.dart';
import 'package:vitrina_app/features/appointments/presentation/viewmodels/booking_view_model.dart';
import 'package:vitrina_app/features/services/domain/entities/service.dart';
import 'package:vitrina_app/features/services/domain/repositories/service_repository.dart';

class MockServiceRepository extends Mock implements ServiceRepository {}

class MockAppointmentRepository extends Mock implements AppointmentRepository {}

void main() {
  late MockServiceRepository serviceRepo;
  late MockAppointmentRepository appointmentRepo;
  late BookAppointmentUseCase useCase;

  final fixedNow = DateTime(2026, 6, 15, 9, 30);
  final fixedToday = DateTime(2026, 6, 15);

  const specialistId = 'spec-1';
  const serviceA = Service(
    id: 'svc-1',
    name: 'Consulta general',
    durationMinutes: 60,
    price: 35.0,
  );
  const serviceB = Service(
    id: 'svc-2',
    name: 'Sesión integral',
    durationMinutes: 90,
    price: 45.0,
  );

  final slot10 = TimeSlot(
    start: DateTime(2026, 6, 15, 10, 0),
    end: DateTime(2026, 6, 15, 11, 0),
  );
  final slot11 = TimeSlot(
    start: DateTime(2026, 6, 15, 11, 0),
    end: DateTime(2026, 6, 15, 12, 0),
  );

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    serviceRepo = MockServiceRepository();
    appointmentRepo = MockAppointmentRepository();
    useCase = BookAppointmentUseCase(appointmentRepo);
  });

  BookingViewModel buildVm({String? preselectedServiceId}) {
    return BookingViewModel(
      serviceRepository: serviceRepo,
      appointmentRepository: appointmentRepo,
      bookAppointmentUseCase: useCase,
      specialistId: specialistId,
      preselectedServiceId: preselectedServiceId,
      now: () => fixedNow,
    );
  }

  test('genera 14 fechas normalizadas desde hoy', () {
    final vm = buildVm();

    expect(vm.days.length, 14);
    expect(vm.days.first, fixedToday);
    expect(vm.days.last, fixedToday.add(const Duration(days: 13)));
    expect(vm.selectedDate, fixedToday);
  });

  test('servicio preseleccionado dispara getAvailableSlots con ids y fecha correctos', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA, serviceB]);
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceB.id,
        date: fixedToday,
      ),
    ).thenAnswer((_) async => [slot10, slot11]);

    final vm = buildVm(preselectedServiceId: serviceB.id);
    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.selectedService?.id, serviceB.id);
    expect(vm.slotsStatus, ViewStatus.data);
    expect(vm.slots, [slot10, slot11]);
    verify(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceB.id,
        date: fixedToday,
      ),
    ).called(1);
  });

  test('ignora preselectedServiceId si no pertenece a los servicios del especialista', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);

    final vm = buildVm(preselectedServiceId: 'inexistente');
    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.selectedService, isNull);
    expect(vm.slotsStatus, ViewStatus.idle);
    verifyNever(
      () => appointmentRepo.getAvailableSlots(
        specialistId: any(named: 'specialistId'),
        serviceId: any(named: 'serviceId'),
        date: any(named: 'date'),
      ),
    );
  });

  test('estado vacío cuando el especialista no ofrece servicios', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const []);

    final vm = buildVm();
    await vm.load();

    expect(vm.status, ViewStatus.empty);
    expect(vm.services, isEmpty);
  });

  test('error de red al cargar servicios expone canRetry true y permite reintentar', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId)).thenThrow(
      const AppException(AppErrorType.network, 'Sin conexión a internet.'),
    );

    final vm = buildVm();
    await vm.load();

    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);

    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);

    await vm.load();
    expect(vm.status, ViewStatus.data);
    expect(vm.services, const [serviceA]);
  });

  test('selectDate limpia el horario seleccionado y carga los nuevos huecos', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: any(named: 'date'),
      ),
    ).thenAnswer((_) async => [slot10]);

    final vm = buildVm(preselectedServiceId: serviceA.id);
    await vm.load();
    vm.selectSlot(slot10);
    expect(vm.selectedSlot, slot10);

    final tomorrow = DateTime(2026, 6, 16, 18, 45);
    await vm.selectDate(tomorrow);

    expect(vm.selectedDate, DateTime(2026, 6, 16));
    expect(vm.selectedSlot, isNull);
    verify(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: DateTime(2026, 6, 16),
      ),
    ).called(1);
  });

  test('descarta respuesta tardía de horarios cuando cambia la fecha antes de resolver', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);

    final firstCompleter = Completer<List<TimeSlot>>();
    final secondCompleter = Completer<List<TimeSlot>>();
    final day1 = DateTime(2026, 6, 16);
    final day2 = DateTime(2026, 6, 17);

    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: day1,
      ),
    ).thenAnswer((_) => firstCompleter.future);

    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: day2,
      ),
    ).thenAnswer((_) => secondCompleter.future);

    final vm = buildVm();
    await vm.load();
    // Elegimos servicio en la fecha inicial (fixedToday) primero:
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: fixedToday,
      ),
    ).thenAnswer((_) async => const []);
    await vm.selectService(serviceA);

    final call1 = vm.selectDate(day1);
    final call2 = vm.selectDate(day2);

    secondCompleter.complete([slot11]);
    await call2;
    expect(vm.slots, [slot11]);
    expect(vm.slotsStatus, ViewStatus.data);

    // Llega tarde la primera respuesta: debe descartarse sin sobrescribir slots
    firstCompleter.complete([slot10]);
    await call1;
    expect(vm.slots, [slot11]);
    expect(vm.selectedDate, day2);
  });

  test('error de red en horarios permite retrySlots independiente', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: fixedToday,
      ),
    ).thenThrow(
      const AppException(AppErrorType.network, 'Sin conexión.'),
    );

    final vm = buildVm(preselectedServiceId: serviceA.id);
    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.slotsStatus, ViewStatus.error);
    expect(vm.canRetrySlots, isTrue);

    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: fixedToday,
      ),
    ).thenAnswer((_) async => [slot10]);

    await vm.retrySlots();
    expect(vm.slotsStatus, ViewStatus.data);
    expect(vm.slots, [slot10]);
  });

  test('confirm exitoso devuelve el turno, llama create con startAt = slot.start y limpia isSubmitting', () async {
    final createdAppt = Appointment(
      id: 'appt-1',
      specialistId: specialistId,
      serviceId: serviceA.id,
      startAt: slot10.start,
      endAt: slot10.end,
      status: AppointmentStatus.pending,
      price: 35.0,
    );

    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: fixedToday,
      ),
    ).thenAnswer((_) async => [slot10]);
    when(
      () => appointmentRepo.create(
        specialistId: specialistId,
        serviceId: serviceA.id,
        startAt: slot10.start,
        notes: 'Puntual por favor',
      ),
    ).thenAnswer((_) async => createdAppt);

    final vm = buildVm(preselectedServiceId: serviceA.id);
    await vm.load();
    vm.selectSlot(slot10);

    final result = await vm.confirm(notes: '  Puntual por favor  ');

    expect(result, isNotNull);
    expect(result!.id, 'appt-1');
    expect(vm.submitError, isNull);
    expect(vm.isSubmitting, isFalse);
    verify(
      () => appointmentRepo.create(
        specialistId: specialistId,
        serviceId: serviceA.id,
        startAt: slot10.start,
        notes: 'Puntual por favor',
      ),
    ).called(1);
  });

  test('confirm sin horario guarda submitError de validación sin llamar a create', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: fixedToday,
      ),
    ).thenAnswer((_) async => [slot10]);

    final vm = buildVm(preselectedServiceId: serviceA.id);
    await vm.load();

    final result = await vm.confirm();

    expect(result, isNull);
    expect(vm.submitError, isNotNull);
    expect(vm.submitError!.type, AppErrorType.validation);
    expect(vm.isSubmitting, isFalse);
    verifyNever(
      () => appointmentRepo.create(
        specialistId: any(named: 'specialistId'),
        serviceId: any(named: 'serviceId'),
        startAt: any(named: 'startAt'),
        notes: any(named: 'notes'),
      ),
    );
  });

  test('confirm con notas mayores a 300 caracteres falla por validación sin llamar a create', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: fixedToday,
      ),
    ).thenAnswer((_) async => [slot10]);

    final vm = buildVm(preselectedServiceId: serviceA.id);
    await vm.load();
    vm.selectSlot(slot10);

    final result = await vm.confirm(notes: 'a' * 301);

    expect(result, isNull);
    expect(vm.submitError?.type, AppErrorType.validation);
    expect(vm.isSubmitting, isFalse);
    verifyNever(
      () => appointmentRepo.create(
        specialistId: any(named: 'specialistId'),
        serviceId: any(named: 'serviceId'),
        startAt: any(named: 'startAt'),
        notes: any(named: 'notes'),
      ),
    );
  });

  test('conflicto 23P01 limpia selectedSlot, recarga horarios y restablece isSubmitting', () async {
    when(() => serviceRepo.getServicesBySpecialist(specialistId))
        .thenAnswer((_) async => const [serviceA]);
    var slotCalls = 0;
    when(
      () => appointmentRepo.getAvailableSlots(
        specialistId: specialistId,
        serviceId: serviceA.id,
        date: fixedToday,
      ),
    ).thenAnswer((_) async {
      slotCalls++;
      return slotCalls == 1 ? [slot10, slot11] : [slot11];
    });
    when(
      () => appointmentRepo.create(
        specialistId: specialistId,
        serviceId: serviceA.id,
        startAt: slot10.start,
        notes: null,
      ),
    ).thenThrow(
      const AppException(
        AppErrorType.conflict,
        'Ese horario ya fue tomado. Elige otro.',
      ),
    );

    final vm = buildVm(preselectedServiceId: serviceA.id);
    await vm.load();
    vm.selectSlot(slot10);

    final result = await vm.confirm();

    expect(result, isNull);
    expect(vm.submitError?.type, AppErrorType.conflict);
    expect(vm.selectedSlot, isNull);
    expect(vm.slots, [slot11]);
    expect(vm.isSubmitting, isFalse);
    expect(slotCalls, 2);
  });
}
