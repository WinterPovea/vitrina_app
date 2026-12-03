import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/services/domain/entities/service.dart';
import 'package:vitrina_app/features/services/domain/repositories/service_repository.dart';
import 'package:vitrina_app/features/specialists/presentation/viewmodels/specialist_services_view_model.dart';

class MockServiceRepository extends Mock implements ServiceRepository {}

void main() {
  late MockServiceRepository repo;
  late SpecialistServicesViewModel vm;

  const specialistId = '20000000-0000-0000-0000-000000000001';
  const service1 = Service(
    id: '30000000-0000-0000-0000-000000000001',
    name: 'Sesión estándar',
    durationMinutes: 45,
    price: 25.00,
  );
  const service2 = Service(
    id: '30000000-0000-0000-0000-000000000002',
    name: 'Sesión avanzada',
    durationMinutes: 60,
    price: 45.00,
  );

  setUp(() {
    repo = MockServiceRepository();
    vm = SpecialistServicesViewModel(repo, specialistId: specialistId);
  });

  group('SpecialistServicesViewModel', () {
    test('carga servicios del especialista con sus precios efectivos', () async {
      when(() => repo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service1, service2]);

      await vm.load();

      expect(vm.status, ViewStatus.data);
      expect(vm.services, hasLength(2));
      expect(vm.services[1].price, 45.00);
      verify(() => repo.getServicesBySpecialist(specialistId)).called(1);
    });

    test('pasa a estado vacío cuando el especialista no ofrece servicios', () async {
      when(() => repo.getServicesBySpecialist(specialistId)).thenAnswer((_) async => const []);

      await vm.load();

      expect(vm.status, ViewStatus.empty);
      expect(vm.services, isEmpty);
    });

    test('select alterna selección y permite cambiar a otro servicio', () async {
      when(() => repo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service1, service2]);
      await vm.load();

      expect(vm.selectedServiceId, isNull);
      expect(vm.selected, isNull);

      vm.select(service1.id);
      expect(vm.selectedServiceId, service1.id);
      expect(vm.selected, service1);

      // Tocar de nuevo el mismo servicio lo deselecciona
      vm.select(service1.id);
      expect(vm.selectedServiceId, isNull);
      expect(vm.selected, isNull);

      // Seleccionar uno y luego cambiar a otro
      vm.select(service1.id);
      vm.select(service2.id);
      expect(vm.selectedServiceId, service2.id);
      expect(vm.selected, service2);
    });

    test('limpia selección si tras recargar el servicio ya no existe', () async {
      when(() => repo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service1, service2]);
      await vm.load();
      vm.select(service2.id);
      expect(vm.selectedServiceId, service2.id);

      when(() => repo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service1]);
      await vm.load();

      expect(vm.selectedServiceId, isNull);
      expect(vm.selected, isNull);
    });

    test('error de red permite reintentar y se recupera', () async {
      when(() => repo.getServicesBySpecialist(specialistId)).thenThrow(
        const AppException(AppErrorType.network, 'Sin conexión'),
      );

      await vm.load();

      expect(vm.status, ViewStatus.error);
      expect(vm.canRetry, isTrue);

      when(() => repo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service1]);

      await vm.load();

      expect(vm.status, ViewStatus.data);
      expect(vm.services, hasLength(1));
    });
  });
}
