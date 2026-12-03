import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/services/domain/entities/category.dart';
import 'package:vitrina_app/features/services/domain/entities/service.dart';
import 'package:vitrina_app/features/services/domain/repositories/service_repository.dart';
import 'package:vitrina_app/features/services/presentation/viewmodels/service_list_view_model.dart';

class MockServiceRepository extends Mock implements ServiceRepository {}

void main() {
  late MockServiceRepository repo;
  late ServiceListViewModel vm;

  const categories = [
    Category(id: 'cat-1', name: 'Básicos'),
    Category(id: 'cat-2', name: 'Especializados'),
  ];
  const service1 = Service(
    id: 'svc-1',
    name: 'Servicio Uno',
    durationMinutes: 30,
    price: 20.0,
    categoryId: 'cat-1',
  );
  const service2 = Service(
    id: 'svc-2',
    name: 'Servicio Dos',
    durationMinutes: 60,
    price: 45.0,
    categoryId: 'cat-2',
  );

  setUp(() {
    repo = MockServiceRepository();
    vm = ServiceListViewModel(repo);
  });

  test('carga inicial exitosa carga categorías y servicios', () async {
    when(() => repo.getCategories()).thenAnswer((_) async => categories);
    when(() => repo.getServices()).thenAnswer((_) async => [service1, service2]);

    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.categories, hasLength(2));
    expect(vm.services, hasLength(2));
    expect(vm.selectedCategoryId, isNull);
  });

  test('selectCategory actualiza selectedCategoryId e invoca getServices(categoryId:) con el id y con null',
      () async {
    when(() => repo.getServices(categoryId: 'cat-1')).thenAnswer((_) async => [service1]);
    when(() => repo.getServices(categoryId: null)).thenAnswer((_) async => [service1, service2]);

    await vm.selectCategory('cat-1');

    expect(vm.selectedCategoryId, 'cat-1');
    expect(vm.status, ViewStatus.data);
    expect(vm.services, [service1]);
    verify(() => repo.getServices(categoryId: 'cat-1')).called(1);

    await vm.selectCategory(null);

    expect(vm.selectedCategoryId, isNull);
    expect(vm.status, ViewStatus.data);
    expect(vm.services, [service1, service2]);
    verify(() => repo.getServices(categoryId: null)).called(1);
  });

  test('estado vacío cuando la categoría no tiene servicios', () async {
    when(() => repo.getServices(categoryId: 'cat-empty')).thenAnswer((_) async => []);

    await vm.selectCategory('cat-empty');

    expect(vm.selectedCategoryId, 'cat-empty');
    expect(vm.status, ViewStatus.empty);
    expect(vm.services, isEmpty);
  });

  test('error de red permite reintentar y se recupera', () async {
    when(() => repo.getCategories()).thenAnswer((_) async => categories);
    when(() => repo.getServices())
        .thenThrow(const AppException(AppErrorType.network, 'Sin conexión'));

    await vm.load();

    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);

    when(() => repo.getServices()).thenAnswer((_) async => [service1]);

    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.services, [service1]);
  });
}
