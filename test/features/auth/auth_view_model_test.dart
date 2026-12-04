import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/features/auth/domain/entities/auth_user.dart';
import 'package:vitrina_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:vitrina_app/features/auth/presentation/viewmodels/auth_view_model.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repo;
  late StreamController<AuthUser?> authStream;

  const demoUser = AuthUser(
    id: 'user-1',
    email: 'cliente@vitrina.test',
    fullName: 'Cliente Demo',
  );

  setUp(() {
    repo = MockAuthRepository();
    authStream = StreamController<AuthUser?>.broadcast();
    when(() => repo.authStateChanges).thenAnswer((_) => authStream.stream);
  });

  tearDown(() async {
    await authStream.close();
  });

  test('toma currentUser inicial y reacciona al stream authStateChanges notificando', () async {
    when(() => repo.currentUser).thenReturn(demoUser);

    final vm = AuthViewModel(repo);
    addTearDown(vm.dispose);

    expect(vm.user, demoUser);
    expect(vm.isAuthenticated, isTrue);

    var notifications = 0;
    vm.addListener(() => notifications++);

    authStream.add(null);
    await Future<void>.delayed(Duration.zero);

    expect(vm.user, isNull);
    expect(vm.isAuthenticated, isFalse);
    expect(notifications, 1);

    authStream.add(demoUser);
    await Future<void>.delayed(Duration.zero);

    expect(vm.isAuthenticated, isTrue);
    expect(notifications, 2);
  });

  test('signIn exitoso devuelve true y restablece isSubmitting', () async {
    when(() => repo.currentUser).thenReturn(null);
    when(() => repo.signIn(email: 'a@b.com', password: 'secret'))
        .thenAnswer((_) async => demoUser);

    final vm = AuthViewModel(repo);
    addTearDown(vm.dispose);

    final ok = await vm.signIn('a@b.com', 'secret');

    expect(ok, isTrue);
    expect(vm.errorMessage, isNull);
    expect(vm.isSubmitting, isFalse);
  });

  test('signIn fallido devuelve false, expone errorMessage, restablece isSubmitting y clearError limpia', () async {
    when(() => repo.currentUser).thenReturn(null);
    when(() => repo.signIn(email: 'a@b.com', password: 'bad')).thenThrow(
      const AppException(AppErrorType.auth, 'Correo o contraseña incorrectos.'),
    );

    final vm = AuthViewModel(repo);
    addTearDown(vm.dispose);

    final ok = await vm.signIn('a@b.com', 'bad');

    expect(ok, isFalse);
    expect(vm.errorMessage, 'Correo o contraseña incorrectos.');
    expect(vm.isSubmitting, isFalse);

    vm.clearError();
    expect(vm.errorMessage, isNull);
  });

  test('signUp devuelve SignUpResult y signOut delega en el repositorio', () async {
    when(() => repo.currentUser).thenReturn(null);
    when(
      () => repo.signUp(
        email: 'nuevo@b.com',
        password: 'secret',
        fullName: 'Nuevo Usuario',
        phone: null,
      ),
    ).thenAnswer((_) async => SignUpResult.signedIn);
    when(() => repo.signOut()).thenAnswer((_) async {});

    final vm = AuthViewModel(repo);
    addTearDown(vm.dispose);

    final signUpRes = await vm.signUp(
      email: 'nuevo@b.com',
      password: 'secret',
      fullName: 'Nuevo Usuario',
    );
    expect(signUpRes, SignUpResult.signedIn);
    expect(vm.isSubmitting, isFalse);

    await vm.signOut();
    verify(() => repo.signOut()).called(1);
    expect(vm.isSubmitting, isFalse);
  });
}
