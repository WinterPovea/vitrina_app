# Módulo: Perfil de especialista y Reseñas (T3 + T4)

Rama: `feature/specialist-profile-reviews`  
Responsable: Integrante 3

## 1. Pantallas y widgets

| Archivo | Responsabilidad |
|---|---|
| `lib/features/specialists/presentation/pages/specialist_detail_page.dart` | Pantalla `/specialists/:id` (`SpecialistDetailPage`). Provee 3 ViewModels independientes con `MultiProvider`, muestra las 3 secciones en un `ListView` con `ResponsiveCenter` y pull-to-refresh, y aloja la barra inferior de contacto y reserva. |
| `lib/features/specialists/presentation/widgets/specialist_header.dart` | Cabecera del perfil (`AvatarImage`, `displayName` en `headlineLarge`, `title`, `RatingBadge`, años de experiencia si existe y `bio`). |
| `lib/features/specialists/presentation/widgets/contact_bar.dart` | Barra inferior fija con `SafeArea`: botón dividido de contacto (WhatsApp con `Brand.successSoft`/`Brand.success`; Llamar con superficie neutra; oculta controles sin número) y `AppButton('Reservar turno')`. |
| `lib/features/reviews/presentation/widgets/review_tile.dart` | Tarjeta individual de reseña: autor (`authorName ?? 'Cliente'`), fecha formateada con `Formatters.monthName`, estrellas accesibles (`Semantics`) y comentario. |
| `lib/features/reviews/presentation/widgets/star_rating_input.dart` | Selector de 1 a 5 estrellas con 5 `IconButton` de tamaño táctil ≥ 48 dp y `tooltip` descriptivo. |
| `lib/features/reviews/presentation/widgets/review_form_sheet.dart` | Hoja modal para crear una reseña y contrato público `showReviewFormSheet`. |

## 2. ViewModels y arquitectura MVVM

Flujo respetado en todo el módulo: **Page/Widget → ViewModel → Repository → `ApiService.guard`**.

| ViewModel | Tipo base | Repositorio inyectado | Responsabilidad y estados |
|---|---|---|---|
| `SpecialistDetailViewModel` | `BaseViewModel` | `SpecialistRepository` | Consulta `getSpecialist(specialistId)` sobre la vista `specialist_overview` (`avgRating`, `reviewCount`). Un `id` inexistente retorna `AppException(notFound)` (`canRetry = false`). |
| `SpecialistServicesViewModel` | `BaseViewModel` | `ServiceRepository` | Consulta `getServicesBySpecialist(specialistId)` (tabla `specialist_services` con `price_override` aplicado). Maneja selección única alternable (`select(id)`) para pasar `serviceId` a la reserva. |
| `ReviewListViewModel` | `BaseViewModel` | `ReviewRepository` | Consulta `getBySpecialist(specialistId)`. Maneja estados de carga, datos, vacío (`"Aún no hay reseñas."`) y error con reintento independiente. |
| `ReviewFormViewModel` | `ChangeNotifier` | `ReviewRepository` | Valida calificación (`1..5`) y longitud de comentario (`≤ 500`) antes de invocar `create(...)`. Traduce errores de red, conflicto `23505` (`"Ese registro ya existe."`) y trigger `P0001` vía `AppException.from(e)`. |

## 3. Contrato público publicado (consumido por Integrante 5)

Archivo: `lib/features/reviews/presentation/widgets/review_form_sheet.dart`

```dart
Future<bool?> showReviewFormSheet(
  BuildContext context, {
  required String appointmentId,
  required String specialistId,
});
```

- Retorna `true` cuando la reseña se guardó correctamente en el servidor.
- Retorna `null` o `false` si el usuario cierra la hoja sin completar el envío.
- Obtiene `ReviewRepository` desde `Provider` (ya registrado en `app_providers.dart`), por lo que el Integrante 5 solo necesita invocarla desde un turno en estado `completed`.

## 4. Decisiones clave

1. **Un ViewModel por sección en `SpecialistDetailPage`:** `BaseViewModel` maneja un único `ViewStatus`; separar cabecera, servicios y reseñas permite que cada bloque muestre carga, datos, vacío o error + **Reintentar** de manera independiente sin bloquear ni recargar las demás secciones.
2. **Reglas de negocio de reseñas delegadas a la BD:** no se duplica en cliente la verificación de si el turno es propio, está en `completed` o ya fue reseñado. El trigger `reviews_before_insert` y la restricción `unique(appointment_id)` en PostgreSQL aplican la regla y `AppException` traduce los códigos (`23505`, `P0001`).
3. **Un servicio por turno:** `SpecialistServicesViewModel.select(id)` permite elegir o deseleccionar un único servicio y navegar con `AppRoutes.book(specialistId, serviceId: selectedServiceId)`.
4. **Contacto seguro:** `Launchers.whatsapp` y `Launchers.call` se invocan solo si el especialista tiene número; si la app externa no abre o lanza excepción, se muestra un `SnackBar` tras verificar `mounted`.
5. **Vocabulario neutro y diseño accesible:** sin términos de un rubro específico, sin colores hardcodeados, contenido en `ResponsiveCenter`, objetivos táctiles ≥ 48 dp y `Semantics`/`tooltip` en controles sin texto.
6. **Alcance diferido/excluido:** galería/lookbook diferida (requiere Storage); favoritos y multi-servicio fuera de v1.

## 5. Pruebas implementadas (`mocktail`, sin API real)

- `test/features/specialist_profile/specialist_detail_view_model_test.dart`
- `test/features/specialist_profile/specialist_services_view_model_test.dart`
- `test/features/specialist_profile/specialist_detail_page_test.dart`
- `test/features/reviews/review_list_view_model_test.dart`
- `test/features/reviews/review_form_view_model_test.dart`
- `test/features/reviews/review_widgets_test.dart`

## 6. Evidencia visual (capturas antes del PR)

Adjuntar al PR las capturas tomadas en dispositivo/emulador con datos reales de Supabase:

| Escenario | Estado | Archivo / captura |
|---|---|---|
| Perfil de especialista — Carga | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Perfil de especialista — Datos (con precio propio y reseñas) | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Perfil de especialista — Vacío (sin servicios / sin reseñas) | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Perfil de especialista — Error de red con "Reintentar" y `notFound` sin "Reintentar" | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
| Hoja modal de reseña — Formulario, validación y error de duplicado (`23505`) | Pendiente de captura en dispositivo | _(adjuntar en PR)_ |
