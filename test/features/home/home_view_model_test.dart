import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/home/presentation/viewmodels/home_view_model.dart';
import 'package:vitrina_app/features/organization/domain/entities/organization.dart';
import 'package:vitrina_app/features/organization/domain/repositories/organization_repository.dart';
import 'package:vitrina_app/features/services/domain/entities/category.dart';
import 'package:vitrina_app/features/services/domain/entities/service.dart';
import 'package:vitrina_app/features/services/domain/repositories/service_repository.dart';
import 'package:vitrina_app/features/specialists/domain/entities/specialist.dart';
import 'package:vitrina_app/features/specialists/domain/repositories/specialist_repository.dart';

class MockOrganizationRepository extends Mock implements OrganizationRepository {}

class MockServiceRepository extends Mock implements ServiceRepository {}

class MockSpecialistRepository extends Mock implements SpecialistRepository {}

void main() {
  late MockOrganizationRepository orgRepo;
  late MockServiceRepository serviceRepo;
  late MockSpecialistRepository specialistRepo;
  late HomeViewModel vm;

  const org = Organization(
    id: 'org-1',
    name: 'Vitrina Studio',
    tagline: 'Atención profesional y reserva en línea',
  );
  const categories = [
    Category(id: 'cat-1', name: 'General'),
    Category(id: 'cat-2', name: 'Premium'),
  ];
  final services = List.generate(
    6,
    (i) => Service(
      id: 'svc-${i + 1}',
      name: 'Servicio ${i + 1}',
      durationMinutes: 45,
      price: 25.0 + i,
    ),
  );
  const specialists = [
    Specialist(id: 'sp-1', organizationId: 'org-1', displayName: 'Ana', avgRating: 4.2, reviewCount: 5),
    Specialist(id: 'sp-2', organizationId: 'org-1', displayName: 'Luis', avgRating: 4.9, reviewCount: 12),
    Specialist(id: 'sp-3', organizationId: 'org-1', displayName: 'Sofía', avgRating: 3.8, reviewCount: 2),
    Specialist(id: 'sp-4', organizationId: 'org-1', displayName: 'Carlos', avgRating: 5.0, reviewCount: 20),
    Specialist(id: 'sp-5', organizationId: 'org-1', displayName: 'Elena', avgRating: 4.7, reviewCount: 8),
    Specialist(id: 'sp-6', organizationId: 'org-1', displayName: 'Marco', avgRating: 4.5, reviewCount: 6),
  ];

  setUp(() {
    orgRepo = MockOrganizationRepository();
    serviceRepo = MockServiceRepository();
    specialistRepo = MockSpecialistRepository();
    vm = HomeViewModel(orgRepo, serviceRepo, specialistRepo);
  });

  test('carga exitosa limita servicios a 4 y ordena top 5 especialistas por avgRating descendente', () async {
    when(() => orgRepo.getCurrent()).thenAnswer((_) async => org);
    when(() => serviceRepo.getCategories()).thenAnswer((_) async => categories);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => services);
    when(() => specialistRepo.getSpecialists()).thenAnswer((_) async => specialists);

    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.organization, org);
    expect(vm.categories, hasLength(2));
    expect(vm.featuredServices, hasLength(4));
    expect(vm.featuredServices.map((s) => s.id), ['svc-1', 'svc-2', 'svc-3', 'svc-4']);
    expect(vm.topSpecialists, hasLength(5));
    expect(vm.topSpecialists.map((s) => s.avgRating), [5.0, 4.9, 4.7, 4.5, 4.2]);
    expect(vm.topSpecialists.map((s) => s.id), ['sp-4', 'sp-2', 'sp-5', 'sp-6', 'sp-1']);
  });

  test('estado vacío cuando servicios y especialistas están vacíos', () async {
    when(() => orgRepo.getCurrent()).thenAnswer((_) async => org);
    when(() => serviceRepo.getCategories()).thenAnswer((_) async => categories);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => []);
    when(() => specialistRepo.getSpecialists()).thenAnswer((_) async => []);

    await vm.load();

    expect(vm.status, ViewStatus.empty);
    expect(vm.featuredServices, isEmpty);
    expect(vm.topSpecialists, isEmpty);
  });

  test('error de red permite reintentar y se recupera al volver a llamar load()', () async {
    when(() => orgRepo.getCurrent()).thenAnswer((_) async => org);
    when(() => serviceRepo.getCategories()).thenAnswer((_) async => categories);
    when(() => serviceRepo.getServices())
        .thenThrow(const AppException(AppErrorType.network, 'Sin conexión'));
    when(() => specialistRepo.getSpecialists()).thenAnswer((_) async => specialists);

    await vm.load();

    expect(vm.status, ViewStatus.error);
    expect(vm.canRetry, isTrue);
    expect(vm.errorMessage, 'Sin conexión');

    when(() => serviceRepo.getServices()).thenAnswer((_) async => services);

    await vm.load();

    expect(vm.status, ViewStatus.data);
    expect(vm.featuredServices, hasLength(4));
    expect(vm.topSpecialists, hasLength(5));
  });
}
