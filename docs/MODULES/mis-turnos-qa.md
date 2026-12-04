# Módulo: Mis turnos y Aseguramiento de Calidad (T6 + T7)

Rama: `feature/my-appointments-qa`  
Responsable: Integrante 5

## 1. Pantallas y widgets

| Archivo | Responsabilidad |
|---|---|
| `lib/features/appointments/presentation/pages/appointments_page.dart` | Pantalla `/appointments` (`AppointmentsPage`). Auto-provee `AppointmentsViewModel`, expone `SegmentedButton` (*Próximos / Historial*), `RefreshIndicator`, `AsyncStateView` con vacíos diferenciados por pestaña, confirmación modal al cancelar y recarga automática al recibir `?refresh=<ts>`. |
| `lib/features/appointments/presentation/widgets/appointment_card.dart` | Tarjeta adaptable del turno: nombre del servicio (`titleMedium`), chip de estado, especialista, fecha/hora (`Formatters.dateLong`), precio (`Formatters.price`), notas opcionales y acciones (`Cancelar turno` y soporte listo para `Dejar reseña` en Fase 2). |
| `lib/features/appointments/presentation/widgets/appointment_status_chip.dart` | Etiqueta accesible en español (*Pendiente / Confirmado / Completado / Cancelado*) con icono + texto visible y contraste WCAG AA ≥ 4.5:1 (nunca depende únicamente del color). |

## 2. ViewModel y flujo MVVM

Flujo completo: **`AppointmentsPage` → `AppointmentsViewModel` → `AppointmentRepository` → `ApiService.guard` → Supabase**.

| Pieza | Rol y decisiones de estado |
|---|---|
| `AppointmentsViewModel` (`BaseViewModel`) | Consulta `getMyAppointments()` (filtra por `client_id` del usuario autenticado y embebe relaciones `specialists(display_name)` y `services(name)`). Separa `upcoming` (activos con `endAt > now()`, orden ascendente por `startAt`) e `history` (pasados, completados o cancelados, orden descendente). Recibe reloj inyectable `DateTime Function()? now` para pruebas deterministas. |
| `cancel(String id)` | Marca `cancelingId`, ejecuta `repository.cancel(id)`, **recarga la lista completa y verifica** que el turno objetivo realmente pasó a `AppointmentStatus.cancelled`. Si sigue activo (rechazo silencioso de RLS en PostgREST con 0 filas afectadas), expone `actionError = 'No se pudo cancelar el turno.'`. Limpia `cancelingId` siempre en `finally`. |

## 3. Contratos consumidos y límites conocidos de v1

1. **Refresco tras reservar (`AppRoutes.refreshParam` / `AppRoutes.appointmentsRefreshed()`):** en `StatefulShellRoute.indexedStack`, la rama `/appointments` permanece viva en memoria tras visitarse una vez. Por ello `_AppointmentsViewState` escucha tanto `GoRouterState.of(context)` en `didChangeDependencies` como cambios de URI en `GoRouter.routerDelegate`: cuando `?refresh=<ts>` cambia, conmuta a la pestaña *Próximos* y dispara `vm.load()` automáticamente sin requerir pull-to-refresh.
2. **Contrato de reseñas (`showReviewFormSheet`, Fase 2):** `AppointmentCard` ya expone el callback `onReview` para turnos en estado `completed`. Una vez que la rama `feature/specialist-profile-reviews` (Integrante 3) se fusione en `main`, en el rebase de Fase 2 se conecta `showReviewFormSheet(context, appointmentId: item.id, specialistId: item.specialistId)` mostrando `SnackBar('Gracias por tu reseña')` cuando retorna `true`.
3. **Límites documentados de v1:**
   - PostgREST devuelve HTTP 204 con 0 filas actualizadas si la política RLS `appt_client_cancel` impide modificar un turno; se mitiga recargando y comprobando `status == cancelled`.
   - No existe consulta previa "¿ya reseñé este turno?": un segundo envío dispara `23505` en PostgreSQL y `AppException` muestra *"Ese registro ya existe."*.

## 4. Batería transversal de pruebas (`mocktail` y `flutter_test`)

- `test/features/appointments/appointments_view_model_test.dart` (orden y partición `upcoming`/`history`, `canCancel`, vacío, error de red + reintento, cancelación exitosa, fallo silencioso RLS y error de red al cancelar).
- `test/features/appointments/appointments_page_test.dart` (vacíos por pestaña, flujo completo de diálogo + cancelación, recarga automática con `?refresh=` en `StatefulShellRoute.indexedStack`, y prueba en horizontal con `TextScaler.linear(2.0)` sin overflow).
- `test/core/app_exception_test.dart` (mapeo exhaustivo de transporte, códigos `PostgrestException`, `AuthException` y errores desconocidos).
- `test/core/base_view_model_test.dart` (transiciones de `ViewStatus`, `canRetry` y seguridad tras `dispose`).
- `test/core/formatters_test.dart` (`Formatters` y bordes adicionales de `Validators`).
- `test/features/auth/auth_view_model_test.dart` (`currentUser`, suscripción `authStateChanges`, `signIn`, `signUp`, `signOut` y `clearError`).
- `test/shared/async_state_view_test.dart` (los 4 estados de `AsyncStateView` y bloqueo de `AppButton` en `isLoading`).
- `test/shared/accessibility_guidelines_test.dart` (`androidTapTargetGuideline`, `labeledTapTargetGuideline` y `textContrastGuideline` sobre `TimeSlotChip`, `AppChoiceChip`, `RatingBadge`, `AppButton` y `AppointmentStatusChip`).

## 5. Evidencia visual (capturas)

| Escenario | Estado | Archivo / captura |
|---|---|---|
| Mis turnos — Carga (`loading`) | Verificado en test / pendiente captura móvil | _(adjuntar en PR)_ |
| Mis turnos — Pestaña Próximos con datos y diálogo de cancelación | Verificado en test / pendiente captura móvil | _(adjuntar en PR)_ |
| Mis turnos — Vacíos por pestaña ("No tienes turnos próximos." / "Aún no tienes historial.") | Verificado en test / pendiente captura móvil | _(adjuntar en PR)_ |
| Mis turnos — Error sin red + botón "Reintentar" | Verificado en test / pendiente captura móvil | _(adjuntar en PR)_ |
| Vista horizontal y escala de fuente 2.0× sin desbordes | Verificado en test / pendiente captura móvil | _(adjuntar en PR)_ |
