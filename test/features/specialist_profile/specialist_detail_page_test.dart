import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/features/reviews/domain/entities/review.dart';
import 'package:vitrina_app/features/reviews/domain/repositories/review_repository.dart';
import 'package:vitrina_app/features/services/domain/entities/service.dart';
import 'package:vitrina_app/features/services/domain/repositories/service_repository.dart';
import 'package:vitrina_app/features/specialists/domain/entities/specialist.dart';
import 'package:vitrina_app/features/specialists/domain/repositories/specialist_repository.dart';
import 'package:vitrina_app/features/specialists/presentation/pages/specialist_detail_page.dart';

class MockSpecialistRepository extends Mock implements SpecialistRepository {}

class MockServiceRepository extends Mock implements ServiceRepository {}

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  late MockSpecialistRepository specialistRepo;
  late MockServiceRepository serviceRepo;
  late MockReviewRepository reviewRepo;

  const specialistId = '20000000-0000-0000-0000-000000000001';
  const specialist = Specialist(
    id: specialistId,
    organizationId: '00000000-0000-0000-0000-000000000001',
    displayName: 'Ana Torres',
    title: 'Especialista Principal',
    bio: 'Atención integral orientada a resultados.',
    yearsExperience: 5,
    phone: '+593999111222',
    whatsapp: '593999111222',
    avgRating: 4.9,
    reviewCount: 8,
  );
  const service = Service(
    id: '30000000-0000-0000-0000-000000000002',
    name: 'Sesión premium',
    durationMinutes: 60,
    price: 45.00,
    description: 'Servicio con precio propio del especialista.',
  );
  final review = Review(
    id: 'rev-1',
    specialistId: specialistId,
    rating: 5,
    createdAt: DateTime(2026, 3, 15),
    authorName: 'Luis Pérez',
    comment: 'Excelente atención.',
  );

  setUp(() {
    specialistRepo = MockSpecialistRepository();
    serviceRepo = MockServiceRepository();
    reviewRepo = MockReviewRepository();
  });

  Widget buildApp({String? initialId}) {
    final id = initialId ?? specialistId;
    final router = GoRouter(
      initialLocation: '/specialists/$id',
      routes: [
        GoRoute(
          path: '/specialists/:id',
          builder: (_, state) => SpecialistDetailPage(
            specialistId: state.pathParameters['id']!,
          ),
          routes: [
            GoRoute(
              path: 'book',
              builder: (_, state) => Scaffold(
                body: Text('BOOK:${state.uri}'),
              ),
            ),
          ],
        ),
      ],
    );

    return MultiProvider(
      providers: [
        Provider<SpecialistRepository>.value(value: specialistRepo),
        Provider<ServiceRepository>.value(value: serviceRepo),
        Provider<ReviewRepository>.value(value: reviewRepo),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  group('SpecialistDetailPage', () {
    testWidgets('muestra cabecera, servicios con precio efectivo y reseñas', (tester) async {
      when(() => specialistRepo.getSpecialist(specialistId)).thenAnswer((_) async => specialist);
      when(() => serviceRepo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service]);
      when(() => reviewRepo.getBySpecialist(specialistId)).thenAnswer((_) async => [review]);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Ana Torres'), findsAtLeastNWidgets(1));
      expect(find.text('Especialista Principal'), findsOneWidget);
      expect(find.text('5 años de experiencia'), findsOneWidget);
      expect(find.text('Sesión premium'), findsOneWidget);
      expect(find.text(r'$45.00'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Luis Pérez'), 200);
      expect(find.text('Luis Pérez'), findsOneWidget);
      expect(find.byTooltip('Contactar por WhatsApp'), findsOneWidget);
      expect(find.byTooltip('Llamar al especialista'), findsOneWidget);
    });

    testWidgets('seleccionar servicio envía serviceId en la ruta de reserva', (tester) async {
      when(() => specialistRepo.getSpecialist(specialistId)).thenAnswer((_) async => specialist);
      when(() => serviceRepo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service]);
      when(() => reviewRepo.getBySpecialist(specialistId)).thenAnswer((_) async => const []);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Agregar'));
      await tester.pumpAndSettle();
      expect(find.text('Elegido'), findsOneWidget);

      await tester.tap(find.text('Reservar turno'));
      await tester.pumpAndSettle();

      expect(
        find.text('BOOK:/specialists/$specialistId/book?serviceId=${service.id}'),
        findsOneWidget,
      );
    });

    testWidgets('sin servicio seleccionado navega a reserva sin serviceId', (tester) async {
      when(() => specialistRepo.getSpecialist(specialistId)).thenAnswer((_) async => specialist);
      when(() => serviceRepo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service]);
      when(() => reviewRepo.getBySpecialist(specialistId)).thenAnswer((_) async => const []);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reservar turno'));
      await tester.pumpAndSettle();

      expect(find.text('BOOK:/specialists/$specialistId/book'), findsOneWidget);
    });

    testWidgets('reintentar en una sección solo recarga esa sección', (tester) async {
      when(() => specialistRepo.getSpecialist(specialistId)).thenAnswer((_) async => specialist);
      when(() => serviceRepo.getServicesBySpecialist(specialistId)).thenThrow(
        const AppException(AppErrorType.network, 'Sin conexión en servicios'),
      );
      when(() => reviewRepo.getBySpecialist(specialistId)).thenAnswer((_) async => const []);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Sin conexión en servicios'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Aún no hay reseñas.'), 200);
      expect(find.text('Aún no hay reseñas.'), findsOneWidget);

      when(() => serviceRepo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const [service]);

      await tester.scrollUntilVisible(find.text('Reintentar'), -200);
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text('Sesión premium'), findsOneWidget);
      verify(() => specialistRepo.getSpecialist(specialistId)).called(1);
      verify(() => serviceRepo.getServicesBySpecialist(specialistId)).called(2);
      verify(() => reviewRepo.getBySpecialist(specialistId)).called(1);
    });

    testWidgets('id inexistente muestra error sin botón Reintentar', (tester) async {
      const missingId = '00000000-0000-0000-0000-000000000000';
      when(() => specialistRepo.getSpecialist(missingId)).thenThrow(
        const AppException(AppErrorType.notFound, 'No se encontró el elemento solicitado.'),
      );
      when(() => serviceRepo.getServicesBySpecialist(missingId))
          .thenAnswer((_) async => const []);
      when(() => reviewRepo.getBySpecialist(missingId)).thenAnswer((_) async => const []);

      await tester.pumpWidget(buildApp(initialId: missingId));
      await tester.pumpAndSettle();

      expect(find.text('No se encontró el elemento solicitado.'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('oculta botones de contacto si no hay teléfono ni WhatsApp', (tester) async {
      const noContact = Specialist(
        id: specialistId,
        organizationId: 'org',
        displayName: 'Carlos Ruiz',
      );
      when(() => specialistRepo.getSpecialist(specialistId)).thenAnswer((_) async => noContact);
      when(() => serviceRepo.getServicesBySpecialist(specialistId))
          .thenAnswer((_) async => const []);
      when(() => reviewRepo.getBySpecialist(specialistId)).thenAnswer((_) async => const []);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.byTooltip('Contactar por WhatsApp'), findsNothing);
      expect(find.byTooltip('Llamar al especialista'), findsNothing);
      expect(find.text('Reservar turno'), findsOneWidget);
    });
  });
}
