import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vitrina_app/features/services/domain/entities/service.dart';
import 'package:vitrina_app/features/services/domain/repositories/service_repository.dart';
import 'package:vitrina_app/features/staff/domain/entities/offered_service.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_profile.dart';
import 'package:vitrina_app/features/staff/domain/repositories/staff_repository.dart';
import 'package:vitrina_app/features/staff/presentation/pages/staff_services_page.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

class _MockServiceRepository extends Mock implements ServiceRepository {}

const _spec = StaffProfile(
  id: 'spec-1',
  organizationId: 'org-1',
  profileId: 'u-1',
  displayName: 'Especialista Uno',
  isActive: true,
);

const _service = Service(
  id: 'svc-1',
  name: 'Servicio Estándar',
  durationMinutes: 60,
  price: 25.0,
);

void main() {
  late _MockStaffRepository staffRepo;
  late _MockServiceRepository serviceRepo;

  setUp(() {
    staffRepo = _MockStaffRepository();
    serviceRepo = _MockServiceRepository();
  });

  testWidgets(
      'guardar precio propio en StaffServicesPage cierra diálogo sin errores y muestra el nuevo precio',
      (tester) async {
    when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => [_service]);
    when(() => staffRepo.getOfferedServices('spec-1')).thenAnswer(
      (_) async => const [OfferedService(serviceId: 'svc-1')],
    );
    when(() => staffRepo.updateOfferedPrice(
          specialistId: 'spec-1',
          serviceId: 'svc-1',
          priceOverride: 38.5,
        )).thenAnswer((_) async {});

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StaffRepository>.value(value: staffRepo),
          Provider<ServiceRepository>.value(value: serviceRepo),
        ],
        child: const MaterialApp(home: StaffServicesPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tu precio: \$25.00 (base)'), findsOneWidget);
    expect(find.text('Precio propio'), findsOneWidget);

    await tester.tap(find.text('Precio propio'));
    await tester.pumpAndSettle();

    final field = find.byType(TextFormField);
    expect(field, findsOneWidget);
    await tester.enterText(field, '38.50');
    await tester.pump();

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Tu precio: \$38.50'), findsOneWidget);
    expect(find.text('Precio actualizado.'), findsOneWidget);
    verify(() => staffRepo.updateOfferedPrice(
          specialistId: 'spec-1',
          serviceId: 'svc-1',
          priceOverride: 38.5,
        )).called(1);
  });

  testWidgets(
      'restablecer a precio base cierra diálogo sin errores y muestra precio base',
      (tester) async {
    when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
    when(() => serviceRepo.getServices()).thenAnswer((_) async => [_service]);
    when(() => staffRepo.getOfferedServices('spec-1')).thenAnswer(
      (_) async => const [OfferedService(serviceId: 'svc-1', priceOverride: 40)],
    );
    when(() => staffRepo.updateOfferedPrice(
          specialistId: 'spec-1',
          serviceId: 'svc-1',
          priceOverride: null,
        )).thenAnswer((_) async {});

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<StaffRepository>.value(value: staffRepo),
          Provider<ServiceRepository>.value(value: serviceRepo),
        ],
        child: const MaterialApp(home: StaffServicesPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tu precio: \$40.00'), findsOneWidget);

    await tester.tap(find.text('Editar precio'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Usar base'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Tu precio: \$25.00 (base)'), findsOneWidget);
    expect(find.text('Precio actualizado.'), findsOneWidget);
  });
}
