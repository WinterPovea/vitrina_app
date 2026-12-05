import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/staff/domain/entities/schedule_entry.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_profile.dart';
import 'package:vitrina_app/features/staff/domain/repositories/staff_repository.dart';
import 'package:vitrina_app/features/staff/presentation/viewmodels/staff_schedule_view_model.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

const _spec = StaffProfile(
  id: 'spec-1',
  organizationId: 'org-1',
  profileId: 'u-1',
  displayName: 'Especialista Uno',
  isActive: true,
);

void main() {
  late _MockStaffRepository repo;

  setUp(() {
    repo = _MockStaffRepository();
  });

  test('carga y agrupa rangos ordenados por día y hora', () async {
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getMySchedule('spec-1')).thenAnswer(
      (_) async => const [
        ScheduleEntry(
          id: 'e2',
          specialistId: 'spec-1',
          weekday: 1,
          startTime: '14:00',
          endTime: '18:00',
        ),
        ScheduleEntry(
          id: 'e1',
          specialistId: 'spec-1',
          weekday: 1,
          startTime: '09:00',
          endTime: '12:00',
        ),
      ],
    );

    final vm = StaffScheduleViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.entriesByWeekday[1]?.map((e) => e.id), ['e1', 'e2']);
  });

  test('rechaza localmente cuando fin <= inicio sin llamar al repositorio', () async {
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getMySchedule('spec-1')).thenAnswer((_) async => []);

    final vm = StaffScheduleViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    final ok = await vm.addEntry(weekday: 2, startTime: '15:00', endTime: '15:00');

    expect(ok, isFalse);
    expect(vm.actionError, contains('posterior'));
    verifyNever(
      () => repo.addScheduleEntry(
        specialistId: any(named: 'specialistId'),
        weekday: any(named: 'weekday'),
        startTime: any(named: 'startTime'),
        endTime: any(named: 'endTime'),
      ),
    );
  });

  test('addEntry maneja conflicto 23P01 con mensaje de rango solapado', () async {
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getMySchedule('spec-1')).thenAnswer((_) async => []);
    when(() => repo.addScheduleEntry(
          specialistId: 'spec-1',
          weekday: 1,
          startTime: '10:00',
          endTime: '12:00',
        )).thenThrow(
      const AppException(
        AppErrorType.conflict,
        'Ese rango se cruza con otro del mismo día.',
      ),
    );

    final vm = StaffScheduleViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    final ok = await vm.addEntry(weekday: 1, startTime: '10:00', endTime: '12:00');

    expect(ok, isFalse);
    expect(vm.actionError, 'Ese rango se cruza con otro del mismo día.');
    expect(vm.isSaving, isFalse);
  });

  test('addEntry y deleteEntry actualizan el estado correctamente', () async {
    const created = ScheduleEntry(
      id: 'e1',
      specialistId: 'spec-1',
      weekday: 3,
      startTime: '09:00',
      endTime: '13:00',
    );
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.getMySchedule('spec-1')).thenAnswer((_) async => []);
    when(() => repo.addScheduleEntry(
          specialistId: 'spec-1',
          weekday: 3,
          startTime: '09:00',
          endTime: '13:00',
        )).thenAnswer((_) async => created);
    when(() => repo.deleteScheduleEntry('e1')).thenAnswer((_) async {});

    final vm = StaffScheduleViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.status, ViewStatus.empty);

    expect(await vm.addEntry(weekday: 3, startTime: '09:00', endTime: '13:00'), isTrue);
    expect(vm.status, ViewStatus.data);
    expect(vm.entries.length, 1);

    expect(await vm.deleteEntry('e1'), isTrue);
    expect(vm.status, ViewStatus.empty);
    expect(vm.entries, isEmpty);
  });
}
