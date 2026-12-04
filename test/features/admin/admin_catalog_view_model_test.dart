import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_category.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_service.dart';
import 'package:vitrina_app/features/admin/domain/repositories/admin_repository.dart';
import 'package:vitrina_app/features/admin/presentation/viewmodels/admin_catalog_view_model.dart';

class _MockAdminRepository extends Mock implements AdminRepository {}

const _cat = AdminCategory(
  id: 'c1',
  organizationId: 'org-1',
  name: 'Categoría A',
  sortOrder: 1,
);

const _svc = AdminService(
  id: 's1',
  organizationId: 'org-1',
  categoryId: 'c1',
  name: 'Servicio 1',
  durationMinutes: 60,
  price: 25,
  isActive: true,
);

void main() {
  late _MockAdminRepository repo;

  setUp(() {
    repo = _MockAdminRepository();
  });

  test('load carga servicios y categorías en paralelo y reintenta tras fallo de red',
      () async {
    when(() => repo.getAllServices())
        .thenThrow(const AppException(AppErrorType.network, 'Sin conexión.'));
    when(() => repo.getAllCategories()).thenAnswer((_) async => [_cat]);

    final vm = AdminCatalogViewModel(repo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);

    when(() => repo.getAllServices()).thenAnswer((_) async => [_svc]);
    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.services.length, 1);
    expect(vm.categories.length, 1);
    expect(vm.categoryNameFor('c1'), 'Categoría A');
  });

  test('saveService valida nombre, duración > 0 y precio >= 0 sin tocar repositorio',
      () async {
    final vm = AdminCatalogViewModel(repo);
    addTearDown(vm.dispose);

    expect(
      await vm.saveService(name: ' ', durationMinutes: 30, price: 10),
      isFalse,
    );
    expect(
      await vm.saveService(name: 'Corte', durationMinutes: 0, price: 10),
      isFalse,
    );
    expect(
      await vm.saveService(name: 'Corte', durationMinutes: 30, price: -1),
      isFalse,
    );

    verifyNever(
      () => repo.createService(
        name: any(named: 'name'),
        durationMinutes: any(named: 'durationMinutes'),
        price: any(named: 'price'),
      ),
    );
  });

  test('saveService crea y actualiza servicios y setServiceActive desactiva',
      () async {
    when(() => repo.createService(
          name: 'Servicio 1',
          durationMinutes: 60,
          price: 25,
          description: null,
          categoryId: 'c1',
          imageUrl: null,
        )).thenAnswer((_) async => _svc);
    when(() => repo.getAllServices()).thenAnswer((_) async => [_svc]);

    final vm = AdminCatalogViewModel(repo);
    addTearDown(vm.dispose);

    expect(
      await vm.saveService(
        name: 'Servicio 1',
        durationMinutes: 60,
        price: 25,
        categoryId: 'c1',
      ),
      isTrue,
    );
    expect(vm.services.single.isActive, isTrue);

    const inactive = AdminService(
      id: 's1',
      organizationId: 'org-1',
      categoryId: 'c1',
      name: 'Servicio 1',
      durationMinutes: 60,
      price: 25,
      isActive: false,
    );
    when(() => repo.setServiceActive('s1', false)).thenAnswer((_) async {});
    when(() => repo.getAllServices()).thenAnswer((_) async => [inactive]);

    expect(await vm.setServiceActive('s1', false), isTrue);
    expect(vm.services.single.isActive, isFalse);
  });

  test('saveCategory crea/edita categorías y maneja error de red', () async {
    when(() => repo.createCategory(name: 'Categoría A', sortOrder: 1))
        .thenAnswer((_) async => _cat);
    when(() => repo.getAllCategories()).thenAnswer((_) async => [_cat]);

    final vm = AdminCatalogViewModel(repo);
    addTearDown(vm.dispose);

    expect(await vm.saveCategory(name: '', sortOrder: 1), isFalse);
    expect(await vm.saveCategory(name: 'Categoría A', sortOrder: 1), isTrue);
    expect(vm.categories.single.name, 'Categoría A');

    when(() => repo.updateCategory(
          categoryId: 'c1',
          name: 'Renombrada',
          sortOrder: 2,
        )).thenThrow(const AppException(AppErrorType.network, 'Sin conexión.'));

    expect(
      await vm.saveCategory(categoryId: 'c1', name: 'Renombrada', sortOrder: 2),
      isFalse,
    );
    expect(vm.actionError, 'Sin conexión.');
    expect(vm.isSubmitting, isFalse);
  });
}
