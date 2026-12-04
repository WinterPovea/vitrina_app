# Módulo: Roles Especialista y Administrador (`staff` + `admin` + `profile`)

**Rama:** `feature/specialists-and-admin`  
**Arquitectura:** Clean Architecture + Feature-First + MVVM (`Page → ViewModel → Repository → ApiService.guard → Supabase`)  
**Migración asociada:** `supabase/migrations/0002_staff_roles.sql`

---

## 1. Resumen funcional

Amplía la aplicación original (orientada solo a clientes) con resolución reactiva de rol de sesión (`client`, `specialist`, `admin`) y dos espacios completos aislados mediante `go_router`:

1. **Sesión y enrutamiento por rol (`features/profile` + `core/router`):**
   - Consulta `public.profiles` para obtener el rol del usuario autenticado (`ProfileRepository` + `SessionRoleViewModel`).
   - Muestra `/splash` mientras resuelve el perfil y `/session-error` (con **Reintentar** y **Cerrar sesión**) si ocurre un error de red o servidor.
   - Aísla las rutas con la función pura `resolveRedirect(...)`: `client` (`/` y rutas cliente), `specialist` (`/staff/**`) y `admin` (`/admin/**`).
2. **Espacio del Especialista (`features/staff`):**
   - **Agenda (`/staff`):** pestañas *Hoy / Próximos / Historial*, datos y contacto directo del cliente (WhatsApp/Llamar), confirmación, finalización (habilita al cliente a reseñar desde *Mis turnos*) y cancelación con confirmación.
   - **Mis servicios (`/staff/services`):** interruptor *Lo ofrezco* sobre el catálogo activo y edición/limpieza de precio propio (`price_override`).
   - **Mi horario (`/staff/schedule`):** franjas semanales agrupadas por día, creación con `showTimePicker` (validación local `fin > inicio` + traducción de conflicto `23P01`), y eliminación confirmada.
   - **Mi perfil (`/staff/profile`):** edición de datos profesionales permitidos por `0002_staff_roles.sql` (sin control de `is_active`), datos de cuenta y cierre de sesión siempre visible incluso si la cuenta aún no está vinculada.
3. **Espacio del Administrador (`features/admin`):**
   - **Especialistas (`/admin`):** listado de activos e inactivos, alta por correo de usuario previamente registrado (RPC `admin_add_specialist` mostrando errores `P0001` literales), edición y activar/desactivar con confirmación (RPC `admin_set_specialist_active`).
   - **Servicios y categorías (`/admin/services`):** pestañas *Servicios* y *Categorías*, alta/edición validada y activar/desactivar servicio (nunca borrado físico por FKs).
   - **Turnos (`/admin/appointments`):** todos los turnos de la organización, filtros por estado y especialista, y cambio de estado respetando la máquina de estados en BD.
   - **Cuenta (`/admin/account`):** datos del perfil administrador y **Cerrar sesión**.
4. **Cierre del flujo de reseñas en cliente (`features/appointments`):**
   - Se conectó `onReview` en `AppointmentsPage` con `showReviewFormSheet(...)` para turnos `completed`, cerrando el recorrido completo *reservar → confirmar → completar → reseñar*.

---

## 2. Pantallas, ViewModels y Repositorios

| Espacio | Pantalla / Ruta | ViewModel | Repositorio(s) |
|---|---|---|---|
| Sesión | `SplashPage` (`/splash`) | `SessionRoleViewModel` | `ProfileRepository` |
| Sesión | `SessionErrorPage` (`/session-error`) | `SessionRoleViewModel`, `AuthViewModel` | `ProfileRepository`, `AuthRepository` |
| Especialista | `StaffAgendaPage` (`/staff`) | `StaffAgendaViewModel` (`BaseViewModel`) | `StaffRepository` |
| Especialista | `StaffServicesPage` (`/staff/services`) | `StaffServicesViewModel` (`BaseViewModel`) | `StaffRepository`, `ServiceRepository` |
| Especialista | `StaffSchedulePage` (`/staff/schedule`) | `StaffScheduleViewModel` (`BaseViewModel`) | `StaffRepository` |
| Especialista | `StaffProfilePage` (`/staff/profile`) | `StaffProfileViewModel` (`BaseViewModel`) | `StaffRepository`, `AuthViewModel` |
| Admin | `AdminSpecialistsPage` (`/admin`) | `AdminSpecialistsViewModel` (`BaseViewModel`) | `AdminRepository` |
| Admin | `AdminCatalogPage` (`/admin/services`) | `AdminCatalogViewModel` (`BaseViewModel`) | `AdminRepository` |
| Admin | `AdminAppointmentsPage` (`/admin/appointments`) | `AdminAppointmentsViewModel` (`BaseViewModel`) | `AdminRepository` |
| Admin | `AdminAccountPage` (`/admin/account`) | `AuthViewModel`, `SessionRoleViewModel` | `AuthRepository`, `ProfileRepository` |

---

## 3. Decisiones técnicas clave

1. **`AuthViewModel` sin cambios de constructor:** `SessionRoleViewModel` se conecta con `ChangeNotifierProxyProvider<AuthViewModel, SessionRoleViewModel>` (`lazy: false`), deduplicando cargas por `userId` y cancelando solicitudes en vuelo al cerrar sesión o cambiar de usuario.
2. **Contratos ajenos intactos:** no se ampliaron `AppointmentRepository`, `SpecialistRepository` ni `ServiceRepository` para no romper pruebas ni dobles de otros módulos; `StaffRepository` y `AdminRepository` manejan entidades y consultas propias.
3. **Verificación post-RLS en actualización de turnos:** PostgREST responde sin excepción con 0 filas si una política RLS impide actualizar; `StaffRepositoryImpl.setAppointmentStatus` y `AdminRepositoryImpl.setAppointmentStatus` releen el turno y verifican que el estado coincide con el solicitado.
4. **Traducción específica de `23P01` en horarios:** `AppException.from` traduce `23P01` como conflicto de turno; en `StaffRepositoryImpl.addScheduleEntry` se intercepta `23P01` para mostrar `"Ese rango se cruza con otro del mismo día."`.
5. **`organization_id` explícito en `AdminRepositoryImpl`:** en `0001_init.sql`, `categories.organization_id` y `services.organization_id` son `NOT NULL` sin `DEFAULT`, por lo que `AdminRepositoryImpl` recibe `AppConfig.organizationId` por constructor.
6. **Seguridad real en Postgres (RLS + triggers + RPC):** el enrutamiento por rol solo organiza la experiencia de usuario; el aislamiento y las transiciones válidas viven en `0001_init.sql` y `0002_staff_roles.sql`.

---

## 4. Pruebas automatizadas (`mocktail` y `flutter_test`)

- `test/core/role_redirect_test.dart` — Matriz completa de `resolveRedirect` y `AppRoutes.homeForRole`.
- `test/features/profile/session_role_view_model_test.dart` — `UserRole.fromString`, `UserProfileModel`, `SessionRoleViewModel` y widget test de `ProxyProvider` + `SessionErrorPage`.
- `test/features/staff/staff_agenda_view_model_test.dart` — Partición *Hoy / Próximos / Historial*, confirmar/completar/cancelar, cuenta no vinculada y error de red/BD.
- `test/features/staff/staff_services_view_model_test.dart` — Catálogo + ofrecidos, toggle, precio propio y errores de red.
- `test/features/staff/staff_schedule_view_model_test.dart` — Agrupación semanal, validación `fin <= inicio`, error `23P01` y eliminación.
- `test/features/staff/staff_profile_view_model_test.dart` — Carga, validaciones y guardado.
- `test/features/staff/staff_pages_widget_test.dart` — Diálogo de confirmación, vista horizontal `2.0×`, directrices de accesibilidad (`≥ 48 dp` y etiquetas) y cuenta no vinculada en `StaffProfilePage`.
- `test/features/admin/admin_specialists_view_model_test.dart` — Activos/inactivos, errores `P0001` de RPC, edición y toggle activo.
- `test/features/admin/admin_catalog_view_model_test.dart` — Servicios/categorías, validaciones locales y desactivación.
- `test/features/admin/admin_appointments_view_model_test.dart` — Filtros por estado/especialista y cambio de estado.
- `test/features/admin/admin_pages_widget_test.dart` — Alta con error `P0001` literal, confirmación de desactivación, vista tablet/horizontal `2.0×` y accesibilidad.
- `test/features/appointments/appointments_page_test.dart` — Caso adicional verificando *"Dejar reseña"* en turno `completed`.

---

## 5. Capturas sugeridas para el documento Word

1. **Redirección y recuperación de sesión:** `/session-error` en modo avión con botones **Reintentar** y **Cerrar sesión**.
2. **Agenda del especialista (`/staff`):** turno `pending` → `confirmed` → `completed` con acciones y contacto directo al cliente.
3. **Cierre del ciclo de reseñas:** *Mis turnos → Historial* (cliente) mostrando el turno `Completado` con botón **Dejar reseña** y la hoja modal abierta.
4. **Mis servicios (`/staff/services`) y Mi horario (`/staff/schedule`):** precio propio configurado y diálogo de rango horario (más captura del aviso de solape `23P01`).
5. **Panel Admin (`/admin` y `/admin/services`):** lista de especialistas activos/inactivos, hoja *"Agregar especialista"* con el texto de ayuda y pestañas *Servicios / Categorías*.
6. **Turnos de la organización (`/admin/appointments`):** filtros combinados por estado y especialista.
