import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vitrina_app/core/error/app_exception.dart';

void main() {
  test('AppException.from conserva instancia si ya es AppException', () {
    const original = AppException(AppErrorType.validation, 'Dato inválido');
    expect(identical(AppException.from(original), original), isTrue);
    expect(original.toString(), contains('Dato inválido'));
  });

  test('errores de transporte (Socket, Timeout, ClientException) mapean a network con isRetryable true', () {
    final socket = AppException.from(const SocketException('Failed host lookup'));
    final timeout = AppException.from(TimeoutException('Timed out'));
    final client = AppException.from(http.ClientException('Connection closed'));

    for (final err in [socket, timeout, client]) {
      expect(err.type, AppErrorType.network);
      expect(err.isRetryable, isTrue);
      expect(err.message, contains('Sin conexión'));
    }
  });

  test('PostgrestException traduce códigos conocidos a tipos y mensajes esperados', () {
    final overlap = AppException.from(
      const PostgrestException(message: 'overlap', code: '23P01'),
    );
    expect(overlap.type, AppErrorType.conflict);
    expect(overlap.message, 'Ese horario ya fue tomado. Elige otro.');
    expect(overlap.isRetryable, isFalse);

    final duplicate = AppException.from(
      const PostgrestException(message: 'unique', code: '23505'),
    );
    expect(duplicate.type, AppErrorType.conflict);
    expect(duplicate.message, 'Ese registro ya existe.');

    final rls = AppException.from(
      const PostgrestException(message: 'forbidden', code: '42501'),
    );
    expect(rls.type, AppErrorType.auth);
    expect(rls.message, 'No tienes permiso para realizar esta acción.');

    final trigger = AppException.from(
      const PostgrestException(
        message: 'Solo puedes reseñar turnos completados.',
        code: 'P0001',
      ),
    );
    expect(trigger.type, AppErrorType.validation);
    expect(trigger.message, 'Solo puedes reseñar turnos completados.');

    final notFound = AppException.from(
      const PostgrestException(message: '0 rows', code: 'PGRST116'),
    );
    expect(notFound.type, AppErrorType.notFound);
    expect(notFound.message, 'No se encontró el elemento solicitado.');
    expect(notFound.isRetryable, isFalse);

    final server = AppException.from(
      const PostgrestException(message: 'internal', code: 'XX000'),
    );
    expect(server.type, AppErrorType.server);
    expect(server.isRetryable, isTrue);
  });

  test('AuthException traduce credenciales inválidas y otros casos de autenticación', () {
    final invalid = AppException.from(const AuthException('Invalid login credentials'));
    expect(invalid.type, AppErrorType.auth);
    expect(invalid.message, 'Correo o contraseña incorrectos.');
    expect(invalid.isRetryable, isFalse);

    final registered = AppException.from(const AuthException('User already registered'));
    expect(registered.message, 'Ese correo ya tiene una cuenta.');

    final unconfirmed = AppException.from(const AuthException('Email not confirmed'));
    expect(unconfirmed.message, 'Confirma tu correo antes de iniciar sesión.');

    final weakPwd = AppException.from(const AuthException('Password should be at least 6 chars'));
    expect(weakPwd.message, contains('mínimo 6 caracteres'));

    final fallback = AppException.from(const AuthException('Rate limit exceeded'));
    expect(fallback.message, 'No se pudo completar la autenticación.');
  });

  test('error desconocido mapea a AppErrorType.unknown sin reintento', () {
    final unknown = AppException.from(StateError('fallo inesperado'));
    expect(unknown.type, AppErrorType.unknown);
    expect(unknown.message, 'Ocurrió un error inesperado.');
    expect(unknown.isRetryable, isFalse);
  });
}
