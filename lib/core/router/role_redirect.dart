import '../../features/profile/domain/entities/user_role.dart';
import '../../features/profile/presentation/viewmodels/session_role_view_model.dart';
import 'app_routes.dart';

/// Función pura que resuelve la redirección de navegación según sesión y rol.
///
/// Reglas:
/// 1. Sin sesión -> solo rutas públicas (`/sign-in`, `/sign-up`), si no -> `/sign-in`.
/// 2. Con sesión y rol en `idle` o `loading` -> `/splash`.
/// 3. Con sesión y rol en `error` -> `/session-error`.
/// 4. Con rol listo: rutas públicas, `/splash` y `/session-error` -> `homeForRole(role)`.
/// 5. Aislamiento de espacios:
///    - `client` solo rutas del flujo cliente (todo lo que no sea `/staff` ni `/admin`).
///    - `specialist` solo `/staff` y `/staff/**`.
///    - `admin` solo `/admin` y `/admin/**`.
String? resolveRedirect({
  required bool isAuthenticated,
  required RoleStatus roleStatus,
  UserRole? role,
  required String location,
}) {
  if (!isAuthenticated) {
    return AppRoutes.isPublic(location) ? null : AppRoutes.signIn;
  }

  if (roleStatus == RoleStatus.idle || roleStatus == RoleStatus.loading) {
    return location == AppRoutes.splash ? null : AppRoutes.splash;
  }

  if (roleStatus == RoleStatus.error) {
    return location == AppRoutes.sessionError ? null : AppRoutes.sessionError;
  }

  final effectiveRole = role ?? UserRole.client;
  final targetHome = AppRoutes.homeForRole(effectiveRole);

  if (AppRoutes.isPublic(location) ||
      location == AppRoutes.splash ||
      location == AppRoutes.sessionError) {
    return targetHome;
  }

  switch (effectiveRole) {
    case UserRole.client:
      if (AppRoutes.isStaffRoute(location) || AppRoutes.isAdminRoute(location)) {
        return targetHome;
      }
      return null;
    case UserRole.specialist:
      return AppRoutes.isStaffRoute(location) ? null : targetHome;
    case UserRole.admin:
      return AppRoutes.isAdminRoute(location) ? null : targetHome;
  }
}
