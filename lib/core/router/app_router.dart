import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/admin/presentation/pages/admin_shell.dart';
import '../../features/appointments/presentation/pages/appointments_page.dart';
import '../../features/appointments/presentation/pages/booking_page.dart';
import '../../features/auth/presentation/pages/sign_in_page.dart';
import '../../features/auth/presentation/pages/sign_up_page.dart';
import '../../features/auth/presentation/viewmodels/auth_view_model.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/home/presentation/pages/home_shell.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/session_error_page.dart';
import '../../features/profile/presentation/pages/splash_page.dart';
import '../../features/profile/presentation/viewmodels/session_role_view_model.dart';
import '../../features/specialists/domain/repositories/specialist_repository.dart';
import '../../features/specialists/presentation/pages/specialist_detail_page.dart';
import '../../features/specialists/presentation/pages/specialists_page.dart';
import '../../features/specialists/presentation/viewmodels/specialist_list_view_model.dart';
import '../../features/staff/presentation/pages/staff_shell.dart';
import '../../shared/widgets/placeholder_page.dart';
import 'app_routes.dart';
import 'role_redirect.dart';

/// Router con rutas protegidas y separación de espacios por rol (`client`, `specialist`, `admin`).
/// `refreshListenable` reacciona tanto a cambios de sesión como a la carga del rol.
GoRouter createAppRouter(AuthViewModel auth, SessionRoleViewModel sessionRole) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: Listenable.merge([auth, sessionRole]),
    redirect: (context, state) => resolveRedirect(
      isAuthenticated: auth.isAuthenticated,
      roleStatus: sessionRole.status,
      role: sessionRole.role,
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: AppRoutes.signIn, builder: (_, __) => const SignInPage()),
      GoRoute(path: AppRoutes.signUp, builder: (_, __) => const SignUpPage()),
      GoRoute(path: AppRoutes.splash, builder: (_, __) => const SplashPage()),
      GoRoute(
        path: AppRoutes.sessionError,
        builder: (_, __) => const SessionErrorPage(),
      ),

      // Espacio Cliente (intacto)
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.home, builder: (_, __) => const HomePage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.specialists,
              // El ViewModel de la pantalla se crea aquí, con sus dependencias desde Provider.
              builder: (context, _) => ChangeNotifierProvider(
                create: (c) => SpecialistListViewModel(c.read<SpecialistRepository>())..load(),
                child: const SpecialistsPage(),
              ),
              routes: [
                GoRoute(
                  path: ':id', // parámetro de ruta
                  builder: (_, state) =>
                      SpecialistDetailPage(specialistId: state.pathParameters['id']!),
                  routes: [
                    GoRoute(
                      path: 'book',
                      builder: (_, state) => BookingPage(
                        specialistId: state.pathParameters['id']!,
                        serviceId: state.uri.queryParameters['serviceId'], // parámetro query
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.appointments, builder: (_, __) => const AppointmentsPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.profile, builder: (_, __) => const ProfilePage()),
          ]),
        ],
      ),

      // Espacio Especialista
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => StaffShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.staffHome,
              builder: (_, __) => const PlaceholderPage(
                title: 'Agenda',
                todo: ['Turnos de hoy, próximos e historial (Fase 2)'],
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.staffServices,
              builder: (_, __) => const PlaceholderPage(
                title: 'Mis servicios',
                todo: ['Catálogo ofrecido y precio propio (Fase 2)'],
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.staffSchedule,
              builder: (_, __) => const PlaceholderPage(
                title: 'Mi horario',
                todo: ['Rangos horarios por día de la semana (Fase 2)'],
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.staffProfile,
              builder: (_, __) => const PlaceholderPage(
                title: 'Mi perfil',
                todo: ['Edición de perfil profesional y cierre de sesión (Fase 2)'],
              ),
            ),
          ]),
        ],
      ),

      // Espacio Admin
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AdminShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminHome,
              builder: (_, __) => const PlaceholderPage(
                title: 'Especialistas',
                todo: ['Alta por correo, edición y activar/desactivar (Fase 3)'],
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminServices,
              builder: (_, __) => const PlaceholderPage(
                title: 'Servicios y categorías',
                todo: ['Gestión del catálogo de la organización (Fase 3)'],
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminAppointments,
              builder: (_, __) => const PlaceholderPage(
                title: 'Turnos',
                todo: ['Listado de turnos de la organización (Fase 3)'],
              ),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AppRoutes.adminAccount,
              builder: (_, __) => const PlaceholderPage(
                title: 'Cuenta',
                todo: ['Datos de cuenta y cierre de sesión (Fase 3)'],
              ),
            ),
          ]),
        ],
      ),
    ],
  );
}
