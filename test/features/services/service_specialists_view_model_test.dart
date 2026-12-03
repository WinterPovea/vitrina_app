import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/services/presentation/viewmodels/service_specialists_view_model.dart';
import 'package:vitrina_app/features/specialists/domain/entities/specialist.dart';
import 'package:vitrina_app/features/specialists/domain/repositories/specialist_repository.dart';

class MockSpecialistRepository extends Mock implements SpecialistRepository {}

void main() {
  late MockSpecialistRepository repo;
  late ServiceSpecialistsViewModel vm;

  const specialist1 = Specialist(
    id: 'sp-1',
    organizationId: 'org-1',
    displayName: 'Ana Pérez',
    avgRating: 4.8,
    reviewCount: 10,
  );
  const specialist2 = Specialist(
    id: 'sp-2',
    organizationId: 'org-1',
    displayName: 'Carlos Ruiz',
    avgRating: 4.6,
    reviewCount: 4,
  );

  setUp(() {
    repo = MockSpecialistRepository();
    vm = ServiceSpecialistsViewModel(repo);
  });

  test('carga exitosa con getSpecialistsByService', () async {
    when(() => repo.getSpecialistsByService('svc-1'))
        .thenAnswer((_) async => [specialist1, specialist2]);

    await vm.load('svc-1');

    expect(vm.status, ViewStatus.data);
    expect(vm.specialists, [specialist1, specialist2]);
    verify(() => repo.getSpecialistsByService('svc-1')).called(1);
  });

  test('estado vacío cuando getSpecialistsByService retorna lista vacía', () async {
    when(() => repo.getSpecialistsByService('svc-2')).thenAnswer((_) async => []);

    await vm.load('svc-2');

    expect(vm.status, ViewStatus.empty);
    expect(vm.specialists, isEmpty);
  });

  test('error permite reintentar y se recupera', () async {
    when(() => repo.getSpecialistsByService('svc-1'))
        .thenThrow(const AppException(AppErrorType.network, 'Sin conexión'));

    await vm.load('svc-1');

    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);

    when(() => repo.getSpecialistsByService('svc-1'))
        .thenAnswer((_) async => [specialist1]);

    await vm.load('svc-1');

    expect(vm.status, ViewStatus.data);
    expect(vm.specialists, [specialist1]);
  });
}
