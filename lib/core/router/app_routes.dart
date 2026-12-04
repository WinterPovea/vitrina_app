import '../../features/profile/domain/entities/user_role.dart';

/// Rutas centralizadas: nunca escribir strings de ruta sueltos en las pantallas.
class AppRoutes {
  const AppRoutes._();

  // Públicas
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';

  // Estado de sesión / resolución de rol
  static const splash = '/splash';
  static const sessionError = '/session-error';

  // Protegidas — Cliente (requieren sesión)
  static const home = '/';
  static const specialists = '/specialists';
  static const appointments = '/appointments';
  static const profile = '/profile';

  // Protegidas — Especialista
  static const staffHome = '/staff';
  static const staffServices = '/staff/services';
  static const staffSchedule = '/staff/schedule';
  static const staffProfile = '/staff/profile';

  // Protegidas — Admin
  static const adminHome = '/admin';
  static const adminServices = '/admin/services';
  static const adminAppointments = '/admin/appointments';
  static const adminAccount = '/admin/account';

  /// /specialists/:id
  static String specialistDetail(String id) => '/specialists/$id';

  /// Query param para forzar recarga de "Mis turnos" tras reservar o cancelar.
  static const refreshParam = 'refresh';

  /// `/appointments?refresh=<marca de tiempo>`
  static String appointmentsRefreshed() =>
      '$appointments?$refreshParam=${DateTime.now().millisecondsSinceEpoch}';

  /// /specialists/:id/book?serviceId=...
  static String book(String specialistId, {String? serviceId}) =>
      '/specialists/$specialistId/book${serviceId == null ? '' : '?serviceId=$serviceId'}';

  static String homeForRole(UserRole role) {
    switch (role) {
      case UserRole.client:
        return home;
      case UserRole.specialist:
        return staffHome;
      case UserRole.admin:
        return adminHome;
    }
  }

  static bool isPublic(String location) => location == signIn || location == signUp;

  static bool isStaffRoute(String location) =>
      location == staffHome || location.startsWith('$staffHome/');

  static bool isAdminRoute(String location) =>
      location == adminHome || location.startsWith('$adminHome/');
}
