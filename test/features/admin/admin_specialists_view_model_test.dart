import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_specialist.dart';
import 'package:vitrina_app/features/admin/domain/repositories/admin_repository.dart';
import 'package:vitrina_app/features/admin/presentation/viewmodels/admin_specialists_view_model.dart';

class _MockAdminRepository extends Mock implements AdminRepository {}

AdminSpecialist _spec(String id, {String name = 'Especialista', bool active = true}) =>
    AdminSpecialist(
      id: id,
      organizationId: 'org-1',
      profileId: 'u-$id',
      displayName: name,
      isActive: active,
    );

void main() {
  late _MockAdminRepository repo;

  setUp(() {
    repo = _MockAdminRepository();
  });

  test('load carga especialistas activos e inactivos y maneja reintento tras error de red',
      () async {
    when(() => repo.getAllSpecialists())
        .thenThrow(const AppException(AppErrorType.network, 'Sin conexión.'));

    final vm = AdminSpecialistsViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);

    when(() => repo.getAllSpecialists()).thenAnswer(
      (_) async => [
        _spec('1', name: 'Activa', active: true),
        _spec('2', name: 'Inactiva', active: false),
      ],
    );

    await vm.load();
    expect(vm.status, ViewStatus.data);
    expect(vm.specialists.length, 2);
    expect(vm.specialists[1].isActive, isFalse);
  });

  test('addSpecialist exitoso agrega y recarga la lista', () async {
    final created = _spec('1', name: 'Nuevo Especialista');
    when(() => repo.addSpecialist(
          email: 'nuevo@demo.com',
          displayName: 'Nuevo Especialista',
          title: 'Profesional',
          bio: null,
          avatarUrl: null,
          phone: null,
          whatsapp: null,
          yearsExperience: 3,
        )).thenAnswer((_) async => created);
    when(() => repo.getAllSpecialists()).thenAnswer((_) async => [created]);

    final vm = AdminSpecialistsViewModel(repo);
    addTearDown(vm.dispose);

    final ok = await vm.addSpecialist(
      email: 'nuevo@demo.com',
      displayName: 'Nuevo Especialista',
      title: 'Profesional',
      yearsExperience: 3,
    );

    expect(ok, isTrue);
    expect(vm.status, ViewStatus.data);
    expect(vm.specialists.single.displayName, 'Nuevo Especialista');
    expect(vm.isSubmitting, isFalse);
  });

  test('addSpecialist preserva errores P0001 de la RPC tal cual', () async {
    const rpcErrors = [
      'No existe un usuario registrado con ese correo. Debe crear su cuenta en la app primero.',
      'Ese usuario ya es especialista',
      'Ese usuario pertenece a otra organización',
    ];

    final vm = AdminSpecialistsViewModel(repo);
    addTearDown(vm.dispose);

    for (final msg in rpcErrors) {
      when(() => repo.addSpecialist(
            email: any(named: 'email'),
            displayName: any(named: 'displayName'),
            title: any(named: 'title'),
            bio: any(named: 'bio'),
            avatarUrl: any(named: 'avatarUrl'),
            phone: any(named: 'phone'),
            whatsapp: any(named: 'whatsapp'),
            yearsExperience: any(named: 'yearsExperience'),
          )).thenThrow(AppException(AppErrorType.validation, msg));

      final ok = await vm.addSpecialist(
        email: 'alguien@demo.com',
        displayName: 'Alguien',
      );

      expect(ok, isFalse);
      expect(vm.actionError, msg);
      expect(vm.isSubmitting, isFalse);
    }
  });

  test('setActive desactiva/reactiva y limpia togglingId ante error de red',
      () async {
    when(() => repo.getAllSpecialists())
        .thenAnswer((_) async => [_spec('1', active: true)]);
    when(() => repo.setSpecialistActive('1', false)).thenAnswer((_) async {});

    final vm = AdminSpecialistsViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();

    when(() => repo.getAllSpecialists())
        .thenAnswer((_) async => [_spec('1', active: false)]);
    expect(await vm.setActive('1', false), isTrue);
    expect(vm.specialists.single.isActive, isFalse);
    expect(vm.togglingId, isNull);

    when(() => repo.setSpecialistActive('1', true))
        .thenThrow(const AppException(AppErrorType.network, 'Sin conexión.'));
    expect(await vm.setActive('1', true), isFalse);
    expect(vm.actionError, 'Sin conexión.');
    expect(vm.togglingId, isNull);
  });

  test('updateSpecialist reemplaza la fila editada en memoria', () async {
    when(() => repo.getAllSpecialists())
        .thenAnswer((_) async => [_spec('1', name: 'Original')]);
    when(() => repo.updateSpecialist(
          specialistId: '1',
          displayName: 'Editado',
          title: null,
          bio: null,
          avatarUrl: null,
          phone: null,
          whatsapp: null,
          yearsExperience: null,
        )).thenAnswer((_) async => _spec('1', name: 'Editado'));

    final vm = AdminSpecialistsViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(
      await vm.updateSpecialist(specialistId: '1', displayName: 'Editado'),
      isTrue,
    );
    expect(vm.specialists.single.displayName, 'Editado');
  });
}
