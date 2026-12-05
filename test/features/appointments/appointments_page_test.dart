import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vitrina_app/core/router/app_routes.dart';
import 'package:vitrina_app/features/appointments/domain/entities/appointment.dart';
import 'package:vitrina_app/features/appointments/domain/repositories/appointment_repository.dart';
import 'package:vitrina_app/features/appointments/presentation/pages/appointments_page.dart';
import 'package:vitrina_app/features/reviews/domain/entities/review.dart';
import 'package:vitrina_app/features/reviews/domain/repositories/review_repository.dart';

class MockAppointmentRepository extends Mock implements AppointmentRepository {}

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  late MockAppointmentRepository repo;

  setUp(() {
    repo = MockAppointmentRepository();
  });

  Appointment futureAppointment({
    String id = 'appt-1',
    AppointmentStatus status = AppointmentStatus.pending,
  }) {
    final start = DateTime.now().add(const Duration(days: 2));
    return Appointment(
      id: id,
      specialistId: 'spec-1',
      serviceId: 'svc-1',
      startAt: start,
      endAt: start.add(const Duration(hours: 1)),
      status: status,
      price: 45.0,
      specialistName: 'Dra. Sofía',
      serviceName: 'Valoración inicial',
    );
  }

  testWidgets('muestra vacíos diferenciados por pestaña cuando no hay turnos', (tester) async {
    when(() => repo.getMyAppointments()).thenAnswer((_) async => const []);

    await tester.pumpWidget(
      Provider<AppointmentRepository>.value(
        value: repo,
        child: const MaterialApp(home: AppointmentsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No tienes turnos próximos.'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('Aún no tienes historial.'), findsOneWidget);
  });

  testWidgets('confirmar cancelación cambia el turno a Cancelado y lo mueve a Historial', (tester) async {
    var calls = 0;
    when(() => repo.getMyAppointments()).thenAnswer((_) async {
      calls++;
      return [
        futureAppointment(
          status: calls == 1
              ? AppointmentStatus.pending
              : AppointmentStatus.cancelled,
        ),
      ];
    });
    when(() => repo.cancel('appt-1')).thenAnswer((_) async {});

    await tester.pumpWidget(
      Provider<AppointmentRepository>.value(
        value: repo,
        child: const MaterialApp(home: AppointmentsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Valoración inicial'), findsOneWidget);
    expect(find.text('Cancelar turno'), findsOneWidget);

    await tester.tap(find.text('Cancelar turno'));
    await tester.pumpAndSettle();

    expect(find.text('¿Cancelar turno?'), findsOneWidget);
    await tester.tap(find.text('Sí, cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('No tienes turnos próximos.'), findsOneWidget);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('Cancelado'), findsOneWidget);
    expect(find.text('Cancelar turno'), findsNothing);
  });

  testWidgets('recarga automáticamente al navegar con ?refresh= dentro de StatefulShellRoute', (tester) async {
    var items = <Appointment>[];
    when(() => repo.getMyAppointments()).thenAnswer((_) async => List.of(items));

    final router = GoRouter(
      initialLocation: AppRoutes.appointments,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.home,
                  builder: (_, __) => const Scaffold(body: Text('Inicio')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.appointments,
                  builder: (_, __) => const AppointmentsPage(),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      Provider<AppointmentRepository>.value(
        value: repo,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No tienes turnos próximos.'), findsOneWidget);

    // El usuario sale a otra pestaña, crea una reserva y navega con ?refresh=
    router.go(AppRoutes.home);
    await tester.pumpAndSettle();

    items = [futureAppointment(id: 'nuevo-1')];
    router.go('${AppRoutes.appointments}?${AppRoutes.refreshParam}=10001');
    await tester.pumpAndSettle();

    expect(find.text('Valoración inicial'), findsOneWidget);
  });

  testWidgets('soporta escala de fuente 2.0x y vista horizontal sin overflow', (tester) async {
    when(() => repo.getMyAppointments())
        .thenAnswer((_) async => [futureAppointment()]);

    tester.view.physicalSize = const Size(840, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      Provider<AppointmentRepository>.value(
        value: repo,
        child: const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: MaterialApp(home: AppointmentsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Valoración inicial'), findsOneWidget);
  });

  testWidgets('turno completado en Historial permite abrir reseña y muestra confirmación',
      (tester) async {
    final reviewRepo = MockReviewRepository();
    when(() => repo.getMyAppointments()).thenAnswer(
      (_) async => [futureAppointment(status: AppointmentStatus.completed)],
    );
    when(
      () => reviewRepo.create(
        appointmentId: 'appt-1',
        specialistId: 'spec-1',
        rating: 5,
        comment: any(named: 'comment'),
      ),
    ).thenAnswer(
      (_) async => Review(
        id: 'rev-1',
        specialistId: 'spec-1',
        rating: 5,
        createdAt: DateTime(2026, 6, 10),
        authorName: 'Cliente',
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppointmentRepository>.value(value: repo),
          Provider<ReviewRepository>.value(value: reviewRepo),
        ],
        child: const MaterialApp(home: AppointmentsPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();

    expect(find.text('Dejar reseña'), findsOneWidget);

    await tester.tap(find.text('Dejar reseña'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('5 estrellas'));
    await tester.pump();
    await tester.tap(find.text('Enviar reseña'));
    await tester.pumpAndSettle();

    expect(find.text('Gracias por tu reseña'), findsOneWidget);
    verify(
      () => reviewRepo.create(
        appointmentId: 'appt-1',
        specialistId: 'spec-1',
        rating: 5,
        comment: any(named: 'comment'),
      ),
    ).called(1);
  });
}
