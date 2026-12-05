import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/services/domain/entities/service.dart';
import 'package:vitrina_app/features/services/domain/repositories/service_repository.dart';
import 'package:vitrina_app/features/staff/domain/entities/offered_service.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_profile.dart';
import 'package:vitrina_app/features/staff/domain/repositories/staff_repository.dart';
import 'package:vitrina_app/features/staff/presentation/viewmodels/staff_services_view_model.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

class _MockServiceRepository extends Mock implements ServiceRepository {}

const _spec = StaffProfile(
  id: 'spec-1',
  organizationId: 'org-1',
  profileId: 'u-1',
  displayName: 'Especialista Uno',
  isActive: true,
);

const _svc1 = Service(id: 's1', name: 'Servicio 1', durationMinutes: 60, price: 25);
const _svc2 = Service(id: 's2', name: 'Servicio 2', durationMinutes: 90, price: 40);

void main() {
  late _MockStaffRepository staffRepo;
  late _MockServiceRepository serviceRepo;

  setUp(() {
    staffRepo = _MockStaffRepository();
    serviceRepo = _MockServiceRepository();
  });

  test('carga catálogo y marca servicios ofrecidos con precio propio', () async {
    when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => [_svc1, _svc2]);
    when(() => staffRepo.getOfferedServices('spec-1')).thenAnswer(
      (_) async => const [OfferedService(serviceId: 's2', priceOverride: 45)],
    );

    final vm = StaffServicesViewModel(staffRepo, serviceRepo);
    addTearDown(vm.dispose);

    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.items.length, 2);
    expect(vm.items[0].isOffered, isFalse);
    expect(vm.items[0].effectivePrice, 25);
    expect(vm.items[1].isOffered, isTrue);
    expect(vm.items[1].priceOverride, 45);
    expect(vm.items[1].effectivePrice, 45);
  });

  test('toggleOffered agrega y quita servicios correctamente', () async {
    when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => [_svc1]);
    when(() => staffRepo.getOfferedServices('spec-1')).thenAnswer((_) async => []);
    when(() => staffRepo.addOfferedService(specialistId: 'spec-1', serviceId: 's1'))
        .thenAnswer((_) async {});
    when(() => staffRepo.removeOfferedService(specialistId: 'spec-1', serviceId: 's1'))
        .thenAnswer((_) async {});

    final vm = StaffServicesViewModel(staffRepo, serviceRepo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(await vm.toggleOffered('s1', true), isTrue);
    expect(vm.items.single.isOffered, isTrue);

    expect(await vm.toggleOffered('s1', false), isTrue);
    expect(vm.items.single.isOffered, isFalse);
  });

  test('savePriceOverride valida monto negativo sin llamar al repositorio', () async {
    when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => [_svc1]);
    when(() => staffRepo.getOfferedServices('spec-1')).thenAnswer(
      (_) async => const [OfferedService(serviceId: 's1')],
    );

    final vm = StaffServicesViewModel(staffRepo, serviceRepo);
    addTearDown(vm.dispose);

    await vm.load();
    final ok = await vm.savePriceOverride('s1', -5);

    expect(ok, isFalse);
    expect(vm.actionError, isNotNull);
    verifyNever(
      () => staffRepo.updateOfferedPrice(
        specialistId: any(named: 'specialistId'),
        serviceId: any(named: 'serviceId'),
        priceOverride: any(named: 'priceOverride'),
      ),
    );
  });

  test('savePriceOverride guarda precio propio y error de red no corrompe el estado',
      () async {
    when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => [_svc1]);
    when(() => staffRepo.getOfferedServices('spec-1')).thenAnswer(
      (_) async => const [OfferedService(serviceId: 's1')],
    );
    when(() => staffRepo.updateOfferedPrice(
          specialistId: 'spec-1',
          serviceId: 's1',
          priceOverride: 32,
        )).thenAnswer((_) async {});

    final vm = StaffServicesViewModel(staffRepo, serviceRepo);
    addTearDown(vm.dispose);

    await vm.load();
    expect(await vm.savePriceOverride('s1', 32), isTrue);
    expect(vm.items.single.priceOverride, 32);

    when(() => staffRepo.updateOfferedPrice(
          specialistId: 'spec-1',
          serviceId: 's1',
          priceOverride: 50,
        )).thenThrow(const AppException(AppErrorType.network, 'Sin conexión.'));

    expect(await vm.savePriceOverride('s1', 50), isFalse);
    expect(vm.actionError, 'Sin conexión.');
    expect(vm.items.single.priceOverride, 32);
    expect(vm.busyServiceId, isNull);
  });
}
