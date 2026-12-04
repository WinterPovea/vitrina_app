# Informe de Aseguramiento de Calidad (QA) — Vitrina App

Responsable QA: Integrante 5 (`feature/my-appointments-qa`)  
Fecha de ejecución: 2026-12-04

## 1. Resumen ejecutivo de controles automáticos

| Control | Comando | Resultado en `feature/my-appointments-qa` | Estado |
|---|---|---|---|
| Análisis estático | `flutter analyze --no-fatal-infos` | 0 errores, 0 warnings | ✅ Aprobado |
| Pruebas automatizadas | `flutter test` | 100% en verde (todas las suites unitarias, de widgets y accesibilidad) | ✅ Aprobado |
| Auditoría de arquitectura | `bash tool/audit.sh` | 9/9 reglas cumplidas (`✓`) | ✅ Aprobado |
| Compilación Android en dispositivo real | `flutter build apk` / `flutter run` en `22111317PG` (Android 14) | Compila, instala y conecta contra Supabase real | ✅ Aprobado |

---

## 2. Matriz de casos de prueba (funcionales, sin red, accesibilidad y adaptable)

| ID | Caso de prueba | Resultado obtenido | Evidencia | Responsable | Estado |
|---|---|---|---|---|---|
| QA-01 | Consulta real de turnos y vacíos por pestaña (*Próximos* / *Historial*) | Usuario sin turnos ve *"No tienes turnos próximos."* y *"Aún no tienes historial."* | `appointments_page.dart`, `appointments_page_test.dart` | Int. 5 | ✅ Aprobado |
| QA-02 | Recarga automática tras reservar (`?refresh=<ts>`) sin pull-to-refresh | En `StatefulShellRoute.indexedStack` detecta cambio de `refresh`, cambia a *Próximos* y ejecuta `load()` | `appointments_page.dart`, `appointments_page_test.dart` | Int. 4 / Int. 5 | ✅ Aprobado |
| QA-03 | Cancelación de turno futuro con confirmación y verificación post-RLS | Pide confirmación en `AlertDialog`, recarga `getMyAppointments()`, valida `status == cancelled` y mueve a *Historial* | `appointments_view_model.dart`, `appointments_view_model_test.dart` | Int. 5 | ✅ Aprobado |
| QA-04 | Bloqueo de cancelación en turnos `completed`, `cancelled` o en curso/pasados | `canCancel` oculta el botón; si RLS rechaza silenciosamente (0 filas), muestra *"No se pudo cancelar el turno."* | `appointments_view_model_test.dart` | Int. 5 | ✅ Aprobado |
| QA-05 | Botón *"Dejar reseña"* en turnos `completed` (`showReviewFormSheet`) | Callback `onReview` listo en `AppointmentCard`; se enlaza tras merge de `feature/specialist-profile-reviews` a `main` | `appointment_card.dart`, `review_form_sheet.dart` | Int. 3 / Int. 5 | 🟡 Fase 2 (esperando merge de Int. 3) |
| QA-06 | Sin conexión: abrir *Mis turnos* o *Home* / *Servicios* | `ApiService.guard` captura `SocketException`/`ClientException` y `AsyncStateView` muestra mensaje de red + botón **Reintentar** | `app_exception_test.dart`, `async_state_view_test.dart` | Todos / Int. 5 | ✅ Aprobado |
| QA-07 | Sin conexión: intentar cancelar un turno activo | Muestra `SnackBar` con mensaje de red, el turno permanece activo en *Próximos* sin estado intermedio corrupto | `appointments_view_model_test.dart` | Int. 5 | ✅ Aprobado |
| QA-08 | Sin conexión: iniciar sesión / registrarse | Muestra *"Sin conexión…"* y `isSubmitting` vuelve a `false` rehabilitando el botón | `auth_view_model_test.dart`, dispositivo `22111317PG` | Int. 1 / Int. 5 | ✅ Aprobado |
| QA-09 | Accesibilidad automatizada (`≥ 48 dp`, etiquetas semánticas y contraste ≥ 4.5:1) | `TimeSlotChip`, `AppChoiceChip`, `RatingBadge`, `AppButton` y `AppointmentStatusChip` pasan `meetsGuideline` | `accessibility_guidelines_test.dart` | Int. 5 | ✅ Aprobado |
| QA-10 | Contraste de paleta base (`Brand.muted` `#655A57` sobre `Brand.canvas` `#FAF6F3`) | Relación de contraste **6.25:1** (supera umbral WCAG AA 4.5:1); `Brand.foreground` alcanza **15.1:1** | `brand.dart`, `accessibility_guidelines_test.dart` | Int. 1 / Int. 5 | ✅ Aprobado |
| QA-11 | Diseño adaptable (horizontal `840×420`, tablet `≥ 600 dp` y fuente `2.0×`) | Contenido centrado con `ResponsiveCenter` (`maxWidth: 640`), `Wrap` en tarjetas y chips sin overflow | `appointments_page_test.dart`, `responsive_center.dart` | Int. 5 | ✅ Aprobado |

---

## 3. Hallazgos detectados durante la auditoría y estado de resolución

| # | Módulo / Archivo | Descripción del hallazgo | Severidad | Dueño | Estado |
|---|---|---|---|---|---|
| H-01 | `feature/booking` · `booking_page.dart` | Uso de `Navigator.of(context).pushReplacementNamed(...)` en vez de `context.go(...)` sobre `MaterialApp.router`, causando excepción al confirmar reserva | Crítica | Int. 4 | ✅ Corregido en rama `feature/booking` |
| H-02 | `feature/booking` · `booking_page.dart` y `booking_summary_bar.dart` | Faltaba `ResponsiveCenter` en el cuerpo de reserva, contador `x/300` de notas y restricción de ancho máximo en la barra inferior | Media | Int. 4 | ✅ Corregido en rama `feature/booking` |
| H-03 | `feature/booking` · `booking_date_strip.dart` | Altura fija (`84 px`) susceptible a overflow vertical con tamaño de fuente `2.0×` y ausencia del indicador `Brand.tertiary` | Media | Int. 4 | ✅ Corregido en rama `feature/booking` |
| H-04 | `feature/booking` · `booking_view_model_test.dart` y `docs/MODULES/reserva.md` | Archivos de pruebas unitarias y documentación de módulo subidos en blanco (0 bytes) | Alta | Int. 4 | ✅ Corregido en rama `feature/booking` (11 tests + doc) |
| H-05 | `shared/widgets/rating_badge.dart` | Cuando `count == 0`, el texto `"Nuevo"` usa `colorScheme.tertiary` (`#C9A86A`) directo sobre superficie clara (~2.15:1 de contraste) | Baja (cosmética/a11y) | Int. 1 / Int. 5 (Fase 2) | 🟡 Documentado para PR `fix/a11y-shared` en Fase 2 |
| H-06 | Entorno local Flutter `3.50.1` vs `android/` congelado | Flutter 3.50.1 valida AGP ≥ `9.1.1` frente a `9.1.0` en `android/settings.gradle.kts` | Informativa | Int. 1 | ✅ Mitigado con `--android-skip-build-dependency-validation` sin tocar archivos congelados |
