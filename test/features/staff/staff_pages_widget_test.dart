import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/features/appointments/domain/entities/appointment.dart';
import 'package:vitrina_app/features/auth/domain/entities/auth_user.dart';
import 'package:vitrina_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:vitrina_app/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_appointment.dart';
import 'package:vitrina_app/features/staff/domain/entities/staff_profile.dart';
import 'package:vitrina_app/features/staff/domain/repositories/staff_repository.dart';
import 'package:vitrina_app/features/staff/presentation/pages/staff_agenda_page.dart';
import 'package:vitrina_app/features/staff/presentation/pages/staff_profile_page.dart';
import 'package:vitrina_app/features/staff/presentation/widgets/staff_appointment_card.dart';

class _MockStaffRepository extends Mock implements StaffRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

const _spec = StaffProfile(
  id: 'spec-1',
  organizationId: 'org-1',
  profileId: 'u-1',
  displayName: 'Especialista Uno',
  title: 'Profesional',
  isActive: true,
);

StaffAppointment _todayAppt({
  String id = 'a-1',
  AppointmentStatus status = AppointmentStatus.pending,
}) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day, 15, 0);
  return StaffAppointment(
    id: id,
    specialistId: 'spec-1',
    serviceId: 'svc-1',
    startAt: start,
    endAt: start.add(const Duration(hours: 1)),
    status: status,
    price: 35.0,
    serviceName: 'Servicio Profesional',
    clientName: 'María López',
    clientPhone: '+593999000111',
  );
}

void main() {
  late _MockStaffRepository staffRepo;

  setUp(() {
    staffRepo = _MockStaffRepository();
  });

  group('StaffAgendaPage — widgets y diseño adaptable', () {
    testWidgets('pide confirmación al cancelar y no muestra acciones en estados finales',
        (tester) async {
      final pending = _todayAppt(id: 'a-1', status: AppointmentStatus.pending);
      final cancelled =
          _todayAppt(id: 'a-1', status: AppointmentStatus.cancelled);

      when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
      when(() => staffRepo.getAgenda('spec-1'))
          .thenAnswer((_) async => [pending]);
      when(() => staffRepo.setAppointmentStatus('a-1', AppointmentStatus.cancelled))
          .thenAnswer((_) async => cancelled);

      await tester.pumpWidget(
        Provider<StaffRepository>.value(
          value: staffRepo,
          child: const MaterialApp(home: StaffAgendaPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('María López'), findsOneWidget);
      expect(find.text('Confirmar'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('¿Cancelar turno?'), findsOneWidget);
      await tester.tap(find.text('Sí, cancelar'));
      await tester.pumpAndSettle();

      // El turno cancelado pasa a Historial sin acciones.
      await tester.tap(find.text('Historial'));
      await tester.pumpAndSettle();

      expect(find.text('Cancelado'), findsOneWidget);
      expect(find.text('Confirmar'), findsNothing);
      expect(find.text('Completar'), findsNothing);
      expect(find.text('Cancelar'), findsNothing);
    });

    testWidgets('soporta orientación horizontal y fuente 2.0x sin overflow',
        (tester) async {
      when(() => staffRepo.getMySpecialist()).thenAnswer((_) async => _spec);
      when(() => staffRepo.getAgenda('spec-1'))
          .thenAnswer((_) async => [_todayAppt()]);

      tester.view.physicalSize = const Size(840, 420);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        Provider<StaffRepository>.value(
          value: staffRepo,
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: MaterialApp(home: StaffAgendaPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Servicio Profesional'), findsOneWidget);
    });
  });

  group('StaffAppointmentCard — accesibilidad', () {
    testWidgets('cumple tamaño táctil >= 48dp y etiquetas semánticas',
        (tester) async {
      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: StaffAppointmentCard(
                  appointment: _todayAppt(),
                  onConfirm: () {},
                  onCancel: () {},
                  onWhatsApp: () {},
                  onCall: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });
  });

  group('StaffProfilePage — cuenta no vinculada y sin auto-desactivación', () {
    testWidgets('cuenta no vinculada muestra aviso sin Reintentar y conserva Cerrar sesión',
        (tester) async {
      final authRepo = _MockAuthRepository();
      final stream = StreamController<AuthUser?>.broadcast();
      addTearDown(stream.close);

      when(() => authRepo.currentUser).thenReturn(
        const AuthUser(id: 'u-1', email: 'staff@demo.com', fullName: 'Staff'),
      );
      when(() => authRepo.authStateChanges).thenAnswer((_) => stream.stream);
      when(() => authRepo.signOut()).thenAnswer((_) async {});
      when(() => staffRepo.getMySpecialist()).thenThrow(
        const AppException(
          AppErrorType.notFound,
          'Tu cuenta aún no está vinculada a un perfil de especialista. Contacta al administrador.',
        ),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<StaffRepository>.value(value: staffRepo),
            ChangeNotifierProvider(create: (_) => AuthViewModel(authRepo)),
          ],
          child: const MaterialApp(home: StaffProfilePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('no está vinculada'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
      expect(find.text('Cerrar sesión'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
    });
  });
}
