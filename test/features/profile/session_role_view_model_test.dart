import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/features/auth/domain/entities/auth_user.dart';
import 'package:vitrina_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:vitrina_app/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:vitrina_app/features/profile/data/models/user_profile_model.dart';
import 'package:vitrina_app/features/profile/domain/entities/user_profile.dart';
import 'package:vitrina_app/features/profile/domain/entities/user_role.dart';
import 'package:vitrina_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:vitrina_app/features/profile/presentation/pages/session_error_page.dart';
import 'package:vitrina_app/features/profile/presentation/viewmodels/session_role_view_model.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

UserProfile _profile(UserRole role, {String id = 'u1'}) => UserProfile(
      id: id,
      organizationId: 'org-1',
      fullName: 'Persona Prueba',
      phone: '0999999999',
      role: role,
    );

void main() {
  group('UserRole.fromString y UserProfileModel.fromJson', () {
    test('parsea roles conocidos y cae a client ante valor desconocido o nulo', () {
      expect(UserRole.fromString('client'), UserRole.client);
      expect(UserRole.fromString('specialist'), UserRole.specialist);
      expect(UserRole.fromString('ADMIN'), UserRole.admin);
      expect(UserRole.fromString('  specialist '), UserRole.specialist);
      expect(UserRole.fromString('otro_rol'), UserRole.client);
      expect(UserRole.fromString(null), UserRole.client);
    });

    test('UserProfileModel.fromJson mapea correctamente campos y rol desconocido', () {
      final model = UserProfileModel.fromJson({
        'id': 'u-9',
        'organization_id': 'org-1',
        'full_name': 'Ana Gómez',
        'phone': '+593999000111',
        'role': 'desconocido',
      });

      expect(model.id, 'u-9');
      expect(model.organizationId, 'org-1');
      expect(model.fullName, 'Ana Gómez');
      expect(model.phone, '+593999000111');
      expect(model.role, UserRole.client);
    });
  });

  group('SessionRoleViewModel', () {
    late _MockProfileRepository repo;
    late SessionRoleViewModel vm;

    setUp(() {
      repo = _MockProfileRepository();
      vm = SessionRoleViewModel(repo);
    });

    tearDown(() => vm.dispose());

    test('inicia en idle sin perfil ni rol', () {
      expect(vm.status, RoleStatus.idle);
      expect(vm.profile, isNull);
      expect(vm.role, isNull);
    });

    test('load() carga perfil y expone el rol correspondiente', () async {
      when(() => repo.getMyProfile())
          .thenAnswer((_) async => _profile(UserRole.specialist));

      final statuses = <RoleStatus>[];
      vm.addListener(() => statuses.add(vm.status));

      await vm.load();

      expect(statuses, [RoleStatus.loading, RoleStatus.ready]);
      expect(vm.role, UserRole.specialist);
      expect(vm.profile?.fullName, 'Persona Prueba');
    });

    test('error de red marca error con canRetry true y reintento recupera ready', () async {
      when(() => repo.getMyProfile()).thenThrow(
        const AppException(AppErrorType.network, 'Sin conexión.'),
      );

      await vm.load();

      expect(vm.status, RoleStatus.error);
      expect(vm.canRetry, isTrue);
      expect(vm.errorMessage, 'Sin conexión.');
      expect(vm.role, isNull);

      when(() => repo.getMyProfile())
          .thenAnswer((_) async => _profile(UserRole.admin));

      await vm.load();

      expect(vm.status, RoleStatus.ready);
      expect(vm.role, UserRole.admin);
    });

    test('clear() reinicia a idle y descarta una carga en vuelo', () async {
      final completer = Completer<UserProfile>();
      when(() => repo.getMyProfile()).thenAnswer((_) => completer.future);

      final future = vm.load();
      expect(vm.status, RoleStatus.loading);

      vm.clear();
      expect(vm.status, RoleStatus.idle);
      expect(vm.role, isNull);

      completer.complete(_profile(UserRole.admin));
      await future;

      expect(vm.status, RoleStatus.idle);
      expect(vm.role, isNull);
    });

    test('syncWithAuth deduplica el mismo userId y recarga al cambiar de usuario', () async {
      when(() => repo.getMyProfile())
          .thenAnswer((_) async => _profile(UserRole.client, id: 'u1'));

      vm.syncWithAuth('u1');
      expect(vm.status, RoleStatus.loading);

      // Segunda invocación con el mismo userId no debe repetir la llamada.
      vm.syncWithAuth('u1');
      await Future<void>.delayed(Duration.zero);

      expect(vm.status, RoleStatus.ready);
      expect(vm.role, UserRole.client);
      verify(() => repo.getMyProfile()).called(1);

      // Cambio a otro usuario dispara nueva carga.
      when(() => repo.getMyProfile())
          .thenAnswer((_) async => _profile(UserRole.admin, id: 'u2'));

      vm.syncWithAuth('u2');
      expect(vm.status, RoleStatus.loading);
      await Future<void>.delayed(Duration.zero);

      expect(vm.status, RoleStatus.ready);
      expect(vm.role, UserRole.admin);
      verify(() => repo.getMyProfile()).called(1);

      // Cierre de sesión limpia el rol.
      vm.syncWithAuth(null);
      expect(vm.status, RoleStatus.idle);
      expect(vm.role, isNull);
    });

    test('no notifica ni lanza excepción si una carga finaliza tras dispose', () async {
      final completer = Completer<UserProfile>();
      when(() => repo.getMyProfile()).thenAnswer((_) => completer.future);

      final localVm = SessionRoleViewModel(repo);
      final future = localVm.load();
      localVm.dispose();

      completer.complete(_profile(UserRole.specialist));
      await expectLater(future, completes);
    });
  });

  group('Integración ProxyProvider y SessionErrorPage', () {
    testWidgets('reintenta carga de rol y permite cerrar sesión desde SessionErrorPage',
        (tester) async {
      final authRepo = _MockAuthRepository();
      final profileRepo = _MockProfileRepository();
      final authStream = StreamController<AuthUser?>.broadcast();
      addTearDown(authStream.close);

      const user = AuthUser(id: 'u1', email: 'staff@demo.com', fullName: 'Staff');
      when(() => authRepo.currentUser).thenReturn(user);
      when(() => authRepo.authStateChanges).thenAnswer((_) => authStream.stream);
      when(() => authRepo.signOut()).thenAnswer((_) async {
        authStream.add(null);
      });
      when(() => profileRepo.getMyProfile()).thenThrow(
        const AppException(AppErrorType.network, 'Sin conexión al servidor.'),
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthRepository>.value(value: authRepo),
            Provider<ProfileRepository>.value(value: profileRepo),
            ChangeNotifierProvider<AuthViewModel>(
              create: (c) => AuthViewModel(c.read<AuthRepository>()),
            ),
            ChangeNotifierProxyProvider<AuthViewModel, SessionRoleViewModel>(
              lazy: false,
              create: (c) => SessionRoleViewModel(c.read<ProfileRepository>()),
              update: (_, auth, sessionRole) =>
                  sessionRole!..syncWithAuth(auth.user?.id),
            ),
          ],
          child: const MaterialApp(home: SessionErrorPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sin conexión al servidor.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);

      // Reintento dispara una segunda consulta al repositorio.
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      verify(() => profileRepo.getMyProfile()).called(2);

      // Cerrar sesión invoca AuthRepository.signOut.
      await tester.tap(find.text('Cerrar sesión'));
      await tester.pumpAndSettle();
      verify(() => authRepo.signOut()).called(1);
    });
  });
}
