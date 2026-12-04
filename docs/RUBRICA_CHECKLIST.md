# Rúbrica → dónde se cumple

| # | Criterio (pts) | Estado | Evidencia en el repositorio |
|---|---|---|---|
| 1 | Interfaz y navegación (1.5) | ✅ Completo (en integración final) | `lib/core/router/app_router.dart` (`StatefulShellRoute.indexedStack`, rutas protegidas, parámetro `:id` y query `serviceId`/`refresh`); pantallas `HomePage`, `SpecialistsPage` (pestañas), `AppointmentsPage`, `ProfilePage` (+ `SpecialistDetailPage` y `BookingPage` en ramas listas para merge). |
| 2 | Autenticación y sesión (2.0) | ✅ Completo y probado | Sign up / Sign in / Sign out reales con Supabase Auth (`lib/features/auth/data/repositories/auth_repository_impl.dart`), sesión cifrada en `SecureSessionStorage` (`flutter_secure_storage`), redirección reactiva con `AuthViewModel` y pruebas en `test/features/auth/auth_view_model_test.dart`. |
| 3 | Datos remotos y modelo (2.5) | ✅ Completo | Maestras `specialists` y `services` (`HomePage`, `SpecialistsPage`, `ServicesTab`, `ServiceSpecialistsSheet`); entidad transaccional `appointments`: consulta remota y cancelación verificada en `AppointmentsPage` / `AppointmentsViewModel` (+ alta transaccional en `BookingPage`). |
| 4 | Clean Architecture, MVVM, Repository (2.0) | ✅ Auditado (`9/9 ✓`) | Separación estricta `presentation → domain → data`, DI por constructor en `lib/core/di/app_providers.dart`, cero fugas del SDK fuera de `data`/`core/network`; verificado automáticamente con `tool/audit.sh`. |
| 5 | Estado, validación y errores (1.0) | ✅ Completo y probado | `BaseViewModel` + `AsyncStateView` (carga, datos, vacío y error con **Reintentar** según `AppException.isRetryable`), `Validators`; pruebas en `test/core/app_exception_test.dart`, `test/core/base_view_model_test.dart` y `test/shared/async_state_view_test.dart`. |
| 6 | Documento y demostración (1.0) | ✅ Insumos listos | Documentación por módulo en `docs/MODULES/home-servicios.md`, `docs/MODULES/mis-turnos-qa.md` (+ `perfil-resenas.md` y `reserva.md`), arquitectura en `docs/ARCHITECTURE.md` e informe en `docs/QA_REPORT.md`. |
| + | Bonus: Diseño adaptable (+0.4) | ✅ Completo | `ResponsiveCenter` (`maxWidth: 640`), `Wrap` adaptable en tarjetas/chips, verificado en orientación horizontal y escala de texto `2.0×` sin desbordes (`test/features/appointments/appointments_page_test.dart`). |
| + | Bonus: Pruebas automatizadas (+0.3) | ✅ Completo | Batería transversal con `mocktail` sin red real cubriendo ViewModels (`Home`, `Services`, `Specialists`, `Appointments`, `Auth`), caso de uso (`BookAppointmentUseCase`), `AppException`, `BaseViewModel`, `Formatters`, `Validators` y widgets. |
| + | Bonus: Accesibilidad (+0.3) | ✅ Completo | Objetivos táctiles ≥ `48 dp`, `Semantics`/`tooltip`, chips de estado con icono + texto y contraste WCAG AA ≥ 4.5:1 validados automáticamente con `meetsGuideline` en `test/shared/accessibility_guidelines_test.dart`. |

## Guion de la demo (5 min)
1. *Problema* (1 min): vitrina multi-organización + gestión de turnos en tiempo real.
2. *En vivo* (2 min): Sign up → explorar Home, especialistas y servicios → reservar turno → ver recarga automática en **Mis turnos** → cancelar turno con confirmación → apagar datos/Wi-Fi para evidenciar error + **Reintentar**.
3. *Código y calidad* (2 min): `app_router.dart` → `AppointmentsViewModel` / `SpecialistListViewModel` → contrato/implementación de repositorio → `ApiService.guard` → `SecureSessionStorage` → ejecución de `flutter test` y `bash tool/audit.sh`.
