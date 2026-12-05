import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/error/app_exception.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/entities/user_role.dart';
import '../../domain/repositories/profile_repository.dart';

/// Estado de carga del rol del usuario autenticado.
enum RoleStatus { idle, loading, ready, error }

/// Gestiona el perfil y el rol de la sesión activa sin alterar [AuthViewModel].
///
/// Se alimenta mediante `ChangeNotifierProxyProvider<AuthViewModel, SessionRoleViewModel>`:
/// al cambiar el `userId` recarga el perfil; al cerrar sesión limpia el estado.
class SessionRoleViewModel extends ChangeNotifier {
  SessionRoleViewModel(this._repository);

  final ProfileRepository _repository;

  RoleStatus _status = RoleStatus.idle;
  UserProfile? _profile;
  AppException? _error;
  String? _userId;
  int _requestId = 0;
  bool _disposed = false;

  RoleStatus get status => _status;
  UserProfile? get profile => _profile;
  UserRole? get role => _profile?.role;
  AppException? get error => _error;
  String get errorMessage =>
      _error?.message ?? 'No se pudo cargar tu perfil de usuario.';
  bool get canRetry => _error?.isRetryable ?? true;

  /// Sincroniza el estado con el usuario actual de autenticación.
  ///
  /// Actualiza las banderas de forma síncrona para que el enrutador vea el
  /// estado inmediato y difiere `notifyListeners()` a un microtask para ser
  /// seguro cuando se invoca desde `ProxyProvider.update` durante el `build`.
  void syncWithAuth(String? userId) {
    if (userId == null) {
      if (_userId == null &&
          _status == RoleStatus.idle &&
          _profile == null &&
          _error == null) {
        return;
      }
      ++_requestId;
      _userId = null;
      _profile = null;
      _error = null;
      _status = RoleStatus.idle;
      _scheduleNotify();
      return;
    }

    if (userId == _userId) return;

    _userId = userId;
    _profile = null;
    _error = null;
    _status = RoleStatus.loading;
    final requestId = ++_requestId;

    Future<void>.microtask(() {
      if (_disposed || requestId != _requestId) return;
      notifyListeners();
      unawaited(_fetchProfile(requestId));
    });
  }

  /// Carga o reintenta la lectura del perfil del usuario autenticado.
  Future<void> load() async {
    final requestId = ++_requestId;
    _status = RoleStatus.loading;
    _error = null;
    notifyListeners();
    await _fetchProfile(requestId);
  }

  /// Limpia completamente el rol y perfil (p. ej. al cerrar sesión).
  void clear() {
    ++_requestId;
    if (_userId == null &&
        _status == RoleStatus.idle &&
        _profile == null &&
        _error == null) {
      return;
    }
    _userId = null;
    _profile = null;
    _error = null;
    _status = RoleStatus.idle;
    notifyListeners();
  }

  Future<void> _fetchProfile(int requestId) async {
    try {
      final fetched = await _repository.getMyProfile();
      if (_disposed || requestId != _requestId) return;
      _profile = fetched;
      _error = null;
      _status = RoleStatus.ready;
      notifyListeners();
    } catch (e) {
      if (_disposed || requestId != _requestId) return;
      _profile = null;
      _error = AppException.from(e);
      _status = RoleStatus.error;
      notifyListeners();
    }
  }

  void _scheduleNotify() {
    Future<void>.microtask(() {
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_requestId;
    super.dispose();
  }
}
