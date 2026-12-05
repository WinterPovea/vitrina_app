import 'package:flutter_test/flutter_test.dart';
import 'package:vitrina_app/core/router/app_routes.dart';
import 'package:vitrina_app/core/router/role_redirect.dart';
import 'package:vitrina_app/features/profile/domain/entities/user_role.dart';
import 'package:vitrina_app/features/profile/presentation/viewmodels/session_role_view_model.dart';

void main() {
  group('resolveRedirect — sin sesión', () {
    test('permite rutas públicas /sign-in y /sign-up', () {
      expect(
        resolveRedirect(
          isAuthenticated: false,
          roleStatus: RoleStatus.idle,
          location: AppRoutes.signIn,
        ),
        isNull,
      );
      expect(
        resolveRedirect(
          isAuthenticated: false,
          roleStatus: RoleStatus.idle,
          location: AppRoutes.signUp,
        ),
        isNull,
      );
    });

    test('redirige cualquier ruta protegida o transitoria a /sign-in', () {
      const protectedRoutes = [
        AppRoutes.home,
        AppRoutes.specialists,
        '/specialists/abc/book',
        AppRoutes.appointments,
        AppRoutes.profile,
        AppRoutes.splash,
        AppRoutes.sessionError,
        AppRoutes.staffHome,
        AppRoutes.staffSchedule,
        AppRoutes.adminHome,
        AppRoutes.adminServices,
      ];

      for (final route in protectedRoutes) {
        expect(
          resolveRedirect(
            isAuthenticated: false,
            roleStatus: RoleStatus.idle,
            location: route,
          ),
          AppRoutes.signIn,
          reason: 'Ruta $route sin sesión debe redirigir a /sign-in',
        );
      }
    });
  });

  group('resolveRedirect — sesión activa con rol cargando/idle', () {
    for (final status in [RoleStatus.idle, RoleStatus.loading]) {
      test('permanece en /splash cuando status=$status', () {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: status,
            location: AppRoutes.splash,
          ),
          isNull,
        );
      });

      test('redirige cualquier otra ruta a /splash cuando status=$status', () {
        const routes = [
          AppRoutes.signIn,
          AppRoutes.signUp,
          AppRoutes.home,
          AppRoutes.staffHome,
          AppRoutes.adminHome,
          AppRoutes.sessionError,
        ];
        for (final route in routes) {
          expect(
            resolveRedirect(
              isAuthenticated: true,
              roleStatus: status,
              location: route,
            ),
            AppRoutes.splash,
            reason: 'Ruta $route con status=$status debe ir a /splash',
          );
        }
      });
    }
  });

  group('resolveRedirect — sesión activa con error al cargar rol', () {
    test('permanece en /session-error', () {
      expect(
        resolveRedirect(
          isAuthenticated: true,
          roleStatus: RoleStatus.error,
          location: AppRoutes.sessionError,
        ),
        isNull,
      );
    });

    test('redirige cualquier otra ruta a /session-error', () {
      const routes = [
        AppRoutes.signIn,
        AppRoutes.splash,
        AppRoutes.home,
        AppRoutes.staffHome,
        AppRoutes.adminHome,
      ];
      for (final route in routes) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.error,
            location: route,
          ),
          AppRoutes.sessionError,
        );
      }
    });
  });

  group('resolveRedirect — rol listo (client)', () {
    test('redirige rutas públicas, /splash y /session-error a /', () {
      for (final route in [
        AppRoutes.signIn,
        AppRoutes.signUp,
        AppRoutes.splash,
        AppRoutes.sessionError,
      ]) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.ready,
            role: UserRole.client,
            location: route,
          ),
          AppRoutes.home,
        );
      }
    });

    test('permite todas las rutas del flujo cliente', () {
      const clientRoutes = [
        AppRoutes.home,
        AppRoutes.specialists,
        '/specialists/123',
        '/specialists/123/book',
        AppRoutes.appointments,
        AppRoutes.profile,
      ];
      for (final route in clientRoutes) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.ready,
            role: UserRole.client,
            location: route,
          ),
          isNull,
          reason: 'Cliente debe poder acceder a $route',
        );
      }
    });

    test('bloquea rutas /staff/** y /admin/** devolviendo a /', () {
      const forbidden = [
        AppRoutes.staffHome,
        AppRoutes.staffServices,
        AppRoutes.staffSchedule,
        AppRoutes.staffProfile,
        AppRoutes.adminHome,
        AppRoutes.adminServices,
        AppRoutes.adminAppointments,
        AppRoutes.adminAccount,
      ];
      for (final route in forbidden) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.ready,
            role: UserRole.client,
            location: route,
          ),
          AppRoutes.home,
          reason: 'Cliente no puede abrir $route',
        );
      }
    });
  });

  group('resolveRedirect — rol listo (specialist)', () {
    test('permite solo /staff y /staff/**', () {
      const staffRoutes = [
        AppRoutes.staffHome,
        AppRoutes.staffServices,
        AppRoutes.staffSchedule,
        AppRoutes.staffProfile,
      ];
      for (final route in staffRoutes) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.ready,
            role: UserRole.specialist,
            location: route,
          ),
          isNull,
        );
      }
    });

    test('redirige rutas públicas, transitorias, cliente y admin a /staff', () {
      const redirected = [
        AppRoutes.signIn,
        AppRoutes.signUp,
        AppRoutes.splash,
        AppRoutes.sessionError,
        AppRoutes.home,
        AppRoutes.specialists,
        AppRoutes.appointments,
        AppRoutes.profile,
        AppRoutes.adminHome,
        AppRoutes.adminServices,
        '/staff-otro',
      ];
      for (final route in redirected) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.ready,
            role: UserRole.specialist,
            location: route,
          ),
          AppRoutes.staffHome,
          reason: 'Especialista en $route debe redirigir a /staff',
        );
      }
    });
  });

  group('resolveRedirect — rol listo (admin)', () {
    test('permite solo /admin y /admin/**', () {
      const adminRoutes = [
        AppRoutes.adminHome,
        AppRoutes.adminServices,
        AppRoutes.adminAppointments,
        AppRoutes.adminAccount,
      ];
      for (final route in adminRoutes) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.ready,
            role: UserRole.admin,
            location: route,
          ),
          isNull,
        );
      }
    });

    test('redirige rutas públicas, transitorias, cliente y staff a /admin', () {
      const redirected = [
        AppRoutes.signIn,
        AppRoutes.signUp,
        AppRoutes.splash,
        AppRoutes.sessionError,
        AppRoutes.home,
        AppRoutes.specialists,
        AppRoutes.appointments,
        AppRoutes.profile,
        AppRoutes.staffHome,
        AppRoutes.staffSchedule,
        '/admin-otro',
      ];
      for (final route in redirected) {
        expect(
          resolveRedirect(
            isAuthenticated: true,
            roleStatus: RoleStatus.ready,
            role: UserRole.admin,
            location: route,
          ),
          AppRoutes.adminHome,
          reason: 'Admin en $route debe redirigir a /admin',
        );
      }
    });
  });

  test('AppRoutes.homeForRole devuelve el destino correcto para cada rol', () {
    expect(AppRoutes.homeForRole(UserRole.client), AppRoutes.home);
    expect(AppRoutes.homeForRole(UserRole.specialist), AppRoutes.staffHome);
    expect(AppRoutes.homeForRole(UserRole.admin), AppRoutes.adminHome);
  });
}
