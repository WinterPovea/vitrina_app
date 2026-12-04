import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_category.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_service.dart';
import 'package:vitrina_app/features/admin/domain/entities/admin_specialist.dart';
import 'package:vitrina_app/features/admin/domain/repositories/admin_repository.dart';
import 'package:vitrina_app/features/admin/presentation/pages/admin_catalog_page.dart';
import 'package:vitrina_app/features/admin/presentation/pages/admin_specialists_page.dart';

class _MockAdminRepository extends Mock implements AdminRepository {}

const _specActive = AdminSpecialist(
  id: 'sp-1',
  organizationId: 'org-1',
  profileId: 'u-1',
  displayName: 'Ana Torres',
  title: 'Especialista Senior',
  isActive: true,
);

const _specInactive = AdminSpecialist(
  id: 'sp-2',
  organizationId: 'org-1',
  profileId: 'u-2',
  displayName: 'Luis Paredes',
  isActive: false,
);

const _cat1 = AdminCategory(
  id: 'c-1',
  organizationId: 'org-1',
  name: 'Categoría General',
  sortOrder: 1,
);

const _svc1 = AdminService(
  id: 's-1',
  organizationId: 'org-1',
  categoryId: 'c-1',
  name: 'Sesión Estándar',
  durationMinutes: 60,
  price: 25.0,
  isActive: true,
);

void main() {
  late _MockAdminRepository repo;

  setUp(() {
    repo = _MockAdminRepository();
  });

  group('AdminSpecialistsPage — alta por correo, confirmación y tablet/horizontal',
      () {
    testWidgets('muestra activos e inactivos, ayuda en alta y error P0001 literal',
        (tester) async {
      const rpcError =
          'No existe un usuario registrado con ese correo. Debe crear su cuenta en la app primero.';
      when(() => repo.getAllSpecialists())
          .thenAnswer((_) async => [_specActive, _specInactive]);
      when(() => repo.addSpecialist(
            email: 'nadie@demo.com',
            displayName: 'Nuevo Perfil',
            title: any(named: 'title'),
            bio: any(named: 'bio'),
            avatarUrl: any(named: 'avatarUrl'),
            phone: any(named: 'phone'),
            whatsapp: any(named: 'whatsapp'),
            yearsExperience: any(named: 'yearsExperience'),
          )).thenThrow(const AppException(AppErrorType.validation, rpcError));

      await tester.pumpWidget(
        Provider<AdminRepository>.value(
          value: repo,
          child: const MaterialApp(home: AdminSpecialistsPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ana Torres'), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
      expect(find.text('Luis Paredes'), findsOneWidget);
      expect(find.text('Inactivo'), findsOneWidget);

      await tester.tap(find.text('Agregar especialista'));
      await tester.pumpAndSettle();

      expect(
        find.text('La persona debe crear su cuenta en la app primero.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Correo de la cuenta registrada'),
        'nadie@demo.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nombre visible'),
        'Nuevo Perfil',
      );

      final submitBtn = find.widgetWithText(FilledButton, 'Agregar especialista');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.text(rpcError), findsOneWidget);
    });

    testWidgets('pide confirmación al desactivar y soporta tablet horizontal 2.0x',
        (tester) async {
      when(() => repo.getAllSpecialists())
          .thenAnswer((_) async => [_specActive]);

      tester.view.physicalSize = const Size(900, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        Provider<AdminRepository>.value(
          value: repo,
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2.0)),
            child: MaterialApp(home: AdminSpecialistsPage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Desactivar'));
      await tester.pumpAndSettle();

      expect(find.text('¿Desactivar especialista?'), findsOneWidget);
    });
  });

  group('AdminCatalogPage — pestañas, accesibilidad y horizontal', () {
    testWidgets('muestra Servicios y Categorías sin overflow en horizontal',
        (tester) async {
      when(() => repo.getAllServices()).thenAnswer((_) async => [_svc1]);
      when(() => repo.getAllCategories()).thenAnswer((_) async => [_cat1]);

      tester.view.physicalSize = const Size(840, 420);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final handle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          Provider<AdminRepository>.value(
            value: repo,
            child: const MaterialApp(home: AdminCatalogPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Sesión Estándar'), findsOneWidget);

        await tester.tap(find.text('Categorías'));
        await tester.pumpAndSettle();

        expect(find.text('Categoría General'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        handle.dispose();
      }
    });
  });
}
