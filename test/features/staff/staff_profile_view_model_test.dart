import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_profile.dart';
import 'package:vitrina_app/features/staff/domain/repositories/staff_repository.dart';
import 'package:vitrina_app/features/staff/presentation/viewmodels/staff_profile_view_model.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

const _spec = StaffProfile(
  id: 'spec-1',
  organizationId: 'org-1',
  profileId: 'u-1',
  displayName: 'Especialista Uno',
  title: 'Profesional Senior',
  yearsExperience: 4,
  isActive: true,
);

void main() {
  late _MockStaffRepository repo;

  setUp(() {
    repo = _MockStaffRepository();
  });

  test('load carga el perfil y error de red permite reintentar', () async {
    when(() => repo.getMySpecialist())
        .thenThrow(const AppException(AppErrorType.network, 'Sin conexión.'));

    final vm = StaffProfileViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);

    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.specialist?.displayName, 'Especialista Uno');
  });

  test('save valida nombre obligatorio y años >= 0 sin llamar al repositorio',
      () async {
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);

    final vm = StaffProfileViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();

    expect(await vm.save(displayName: '   '), isFalse);
    expect(vm.saveError, isNotNull);

    expect(await vm.save(displayName: 'Nombre', yearsExperience: -1), isFalse);
    expect(vm.saveError, isNotNull);

    verifyNever(
      () => repo.updateMyProfile(
        specialistId: any(named: 'specialistId'),
        displayName: any(named: 'displayName'),
      ),
    );
  });

  test('save actualiza el perfil y maneja error de red limpiando isSaving',
      () async {
    const updated = StaffProfile(
      id: 'spec-1',
      organizationId: 'org-1',
      profileId: 'u-1',
      displayName: 'Nombre Nuevo',
      title: 'Especialista Principal',
      yearsExperience: 6,
      isActive: true,
    );
    when(() => repo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => repo.updateMyProfile(
          specialistId: 'spec-1',
          displayName: 'Nombre Nuevo',
          title: 'Especialista Principal',
          bio: null,
          avatarUrl: null,
          phone: null,
          whatsapp: null,
          yearsExperience: 6,
        )).thenAnswer((_) async => updated);

    final vm = StaffProfileViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    final ok = await vm.save(
      displayName: 'Nombre Nuevo',
      title: 'Especialista Principal',
      yearsExperience: 6,
    );

    expect(ok, isTrue);
    expect(vm.specialist?.displayName, 'Nombre Nuevo');
    expect(vm.isSaving, isFalse);

    when(() => repo.updateMyProfile(
          specialistId: 'spec-1',
          displayName: 'Otro',
          title: null,
          bio: null,
          avatarUrl: null,
          phone: null,
          whatsapp: null,
          yearsExperience: null,
        )).thenThrow(const AppException(AppErrorType.network, 'Sin conexión.'));

    expect(await vm.save(displayName: 'Otro'), isFalse);
    expect(vm.saveError, 'Sin conexión.');
    expect(vm.isSaving, isFalse);
  });
}
