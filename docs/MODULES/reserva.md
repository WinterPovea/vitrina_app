# Módulo: Reservar turno (T5 — Entidad transaccional)

Rama: `feature/booking`  
Responsable: Integrante 4

## 1. Pantallas y widgets

| Archivo | Responsabilidad |
|---|---|
| `lib/features/appointments/presentation/pages/booking_page.dart` | Pantalla `/specialists/:id/book?serviceId=` (`BookingPage`). Auto-provee `BookingViewModel` con `ChangeNotifierProvider`, presenta las secciones numeradas dentro de `ResponsiveCenter` y redirige tras confirmar a `AppRoutes.appointmentsRefreshed()` con `context.go`. |
| `lib/features/appointments/presentation/widgets/booking_date_strip.dart` | Tira horizontal de 14 días desde la fecha actual con altura escalable según `TextScaler`, indicador `Brand.tertiary` en el día elegido, objetivo táctil ≥ 48 dp y etiqueta `Semantics` completa. |
| `lib/features/appointments/presentation/widgets/booking_slot_grid.dart` | Rejilla adaptable (`Wrap` de `TimeSlotChip`) gobernada por `AsyncStateView` independiente para los 4 estados de horarios (`loading`, `data`, `empty`, `error` + **Reintentar**). |
| `lib/features/appointments/presentation/widgets/booking_summary_bar.dart` | Barra inferior fija con `SafeArea` y ancho restringido (`maxContentWidth`): muestra resumen del servicio, fecha/hora (`Formatters.dateLong`), precio efectivo (`Formatters.price`) y botón `AppButton('Confirmar turno')`. |

## 2. ViewModel, Caso de Uso y flujo MVVM

Flujo completo: **`BookingPage` → `BookingViewModel` → `BookAppointmentUseCase` / Repositorios → `ApiService.guard` → Supabase**.

| Pieza | Rol y estados gestionados |
|---|---|
| `BookingViewModel` (`BaseViewModel`) | `status` base gobierna la carga de servicios (`ServiceRepository.getServicesBySpecialist`). Si llega `preselectedServiceId` válido, lo selecciona y consulta horarios de inmediato; si no coincide, lo ignora sin fallar. Expone un segundo eje de estado independiente (`slotsStatus`, `slotsError`, `canRetrySlots`) para `AppointmentRepository.getAvailableSlots` y el estado de envío (`isSubmitting`, `submitError`). |
| `BookAppointmentUseCase` | Valida reglas de dominio reutilizables antes de tocar la red: horario obligatorio (`slot != null`), horario futuro (`slot.start.isAfter(now)`) y notas opcionales de hasta 300 caracteres (`maxNotesLength`). |

## 3. Reglas que viven en la Base de Datos (no en el cliente)

Para garantizar integridad transaccional multi-usuario, el cliente **solo** envía `specialist_id`, `service_id`, `start_at` y `notes`:

1. **Trigger de inserción en `appointments`:** asigna `client_id = auth.uid()`, `organization_id`, calcula `end_at = start_at + duration_minutes`, congela `price_at_booking` (respetando `price_override` en `specialist_services` si existe) e inicializa `status = 'pending'`.
2. **Disponibilidad horaria (RPC `get_available_slots`):** genera huecos cada 30 minutos dentro del horario semanal del especialista descontando turnos activos y horas ya transcurridas.
3. **Restricción anti-solape (`no_double_booking` — código `23P01`):** impide doble reserva sobre rangos `[start_at, end_at)` superpuestos del mismo especialista. `ApiService.guard` / `AppException` traduce `23P01` a `AppErrorType.conflict` (`"Ese horario ya fue tomado. Elige otro."`).

## 4. Decisiones técnicas clave

1. **Un servicio por turno (alcance v1):** simplifica el cálculo atómico de duración y precio en PostgreSQL; seleccionar otro servicio reinicia el horario elegido y vuelve a consultar disponibilidad.
2. **Prevención de condiciones de carrera en horarios (`_slotsRequestId`):** cada cambio rápido de fecha o servicio incrementa un contador de solicitud; si una respuesta anterior resuelve tarde, se descarta para evitar parpadeos o huecos obsoletos.
3. **Recuperación automática ante conflicto (`23P01`):** si otro cliente toma el mismo horario antes de confirmar (o si una respuesta de red previa se perdió tras haberse guardado el registro en el servidor), `confirm` captura `AppErrorType.conflict`, limpia `selectedSlot` y recarga automáticamente los horarios disponibles del día.
4. **Husos horarios (supuesto documentado):** los `TimeSlot` se reciben desde Supabase en UTC (`timestamptz`) y se presentan siempre en hora local mediante `toLocal()` (`Formatters.time` y `Formatters.dateLong`). Se asume para v1 que el dispositivo del cliente opera en la misma zona horaria configurada en `organizations.timezone` (`America/Guayaquil`, Ecuador).
5. **Contrato de refresco con "Mis turnos":** al crear la reserva con éxito, se navega mediante `context.go(AppRoutes.appointmentsRefreshed())` (`/appointments?refresh=<timestamp>`) para que el módulo del Integrante 5 detecte el cambio y recargue sin requerir pull-to-refresh manual.

## 5. Pruebas implementadas (`mocktail`, sin API real)

- `test/features/book_appointment_use_case_test.dart` (reglas del caso de uso).
- `test/features/booking/booking_view_model_test.dart` (11 pruebas unitarias integrando `BookingViewModel` + `BookAppointmentUseCase` real sobre repositorios mockeados: 14 fechas, preselección válida/inválida, vacío, error de red + reintento en servicios y horarios, limpieza al cambiar fecha, descarte de respuestas tardías con `Completer`, confirmación exitosa, validación sin horario y notas > 300 caracteres, y conflicto `23P01` con recarga automática).

## 6. Evidencia visual (capturas antes del PR)

| Escenario | Estado | Archivo / captura |
|---|---|---|
| Reserva — Carga de servicios y carga independiente de horarios | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Reserva — Datos completos (servicio con precio propio, fecha, horarios y resumen) | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Reserva — Día sin horarios disponibles (`empty`) | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Reserva — Error sin conexión con botón "Reintentar" | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Reserva — Conflicto de horario (`23P01`) y redirección a Mis turnos | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
