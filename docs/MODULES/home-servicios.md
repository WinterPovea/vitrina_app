# Módulo Home + Especialistas y Servicios (T1 + T2)

**Rama:** `feature/home-services`  
**Responsable:** Integrante 2  
**Arquitectura:** Clean Architecture + MVVM (`Page → ViewModel (BaseViewModel) → Repository → ApiService.guard → Supabase`)

---

## 1. Pantallas y componentes implementados

### 1.1 `HomePage` (`lib/features/home/presentation/pages/home_page.dart`)
- Reemplazó `PlaceholderPage` manteniendo intacta la firma pública `const HomePage({super.key});`.
- Se auto-provee `HomeViewModel` mediante `ChangeNotifierProvider` e invoca `..load()`.
- Utiliza `AsyncStateView` para cubrir los 4 estados obligatorios (`loading`, `data`, `empty`, `error` con botón **Reintentar**) y `RefreshIndicator(onRefresh: vm.load)` dentro de `ResponsiveCenter`.
- Secciones presentadas en el `ListView`:
  1. **`HomeHero`** (`lib/features/home/presentation/widgets/home_hero.dart`): muestra el nombre (`textTheme.headlineLarge`) y el tagline (`textTheme.bodyLarge`) de la organización junto con `AppButton(label: 'Explorar servicios')`.
  2. **`CategoryChipRow`** (`lib/features/home/presentation/widgets/category_chip_row.dart`): `SectionHeader(title: 'Categorías')` con fila horizontal de `AppChoiceChip`.
  3. **Servicios destacados**: `SectionHeader(title: 'Servicios destacados', actionLabel: 'Ver todos')` con hasta 4 tarjetas `ServiceCard` y símbolo de moneda resuelto con `_symbol(org.currency)`.
  4. **Especialistas destacados**: `SectionHeader(title: 'Especialistas destacados')` con hasta 5 tarjetas `SpecialistCard` ordenadas por calificación promedio (`avgRating`).

### 1.2 `SpecialistsPage` con pestañas (`lib/features/specialists/presentation/pages/specialists_page.dart`)
- Conserva `const SpecialistsPage({super.key});` e incorpora `DefaultTabController(length: 2)` con `TabBar` en el `AppBar` (`"Por especialistas"` / `"Por servicios"`) bajo el título genérico `"Especialistas y servicios"`.
- **Pestaña `"Por especialistas"` (`_SpecialistsTab`)**: encapsula la búsqueda con `TextEditingController` (con `dispose()`), `RefreshIndicator` y `AsyncStateView`, consumiendo el `SpecialistListViewModel` provisto por el router.
- **Pestaña `"Por servicios"` (`ServicesTab`)**: consulta la segunda entidad maestra en la misma pantalla (evidencia del criterio 3 de la rúbrica).

### 1.3 `ServicesTab` (`lib/features/services/presentation/pages/services_tab.dart`)
- Se auto-provee `ServiceListViewModel` y muestra una fila horizontal persistente de `AppChoiceChip` (`"Todos"` + categorías) sobre un `AsyncStateView` con `RefreshIndicator`.
- Renderiza cada servicio con `ServiceCard` (sin `onSelect`) envuelto en `Semantics(button: true)` + `InkWell` (altura mínima `AppSpacing.minTap`) para abrir `ServiceSpecialistsSheet`.
- Mensaje de estado vacío: `'No hay servicios en esta categoría.'`.

### 1.4 `ServiceSpecialistsSheet` (`lib/features/services/presentation/widgets/service_specialists_sheet.dart`)
- Hoja modal (`showModalBottomSheet` con `useSafeArea`, `isScrollControlled` y borde superior `AppSpacing.radiusSheet`) que auto-provee `ServiceSpecialistsViewModel` y carga los especialistas del servicio seleccionado.
- Lista `SpecialistCard` y al seleccionar un especialista navega a la pantalla de reserva con `?serviceId=` preseleccionado.
- Mensaje de estado vacío: `'Aún no hay especialistas para este servicio.'`.

---

## 2. ViewModels

| ViewModel | Dependencias (por constructor) | Estado y métodos principales |
|---|---|---|
| `HomeViewModel` (`lib/features/home/presentation/viewmodels/home_view_model.dart`) | `OrganizationRepository`, `ServiceRepository`, `SpecialistRepository` | `organization`, `categories`, `featuredServices` (máx. 4), `topSpecialists` (ordenado por `avgRating` desc., máx. 5). `load()` ejecuta las 4 consultas en paralelo con `Future.wait` y marca vacío cuando no hay servicios ni especialistas. |
| `ServiceListViewModel` (`lib/features/services/presentation/viewmodels/service_list_view_model.dart`) | `ServiceRepository` | `categories`, `services`, `selectedCategoryId`. `load()` consulta categorías y servicios con `Future.wait`; `selectCategory(String? id)` actualiza el filtro y recarga solo los servicios. |
| `ServiceSpecialistsViewModel` (`lib/features/services/presentation/viewmodels/service_specialists_view_model.dart`) | `SpecialistRepository` | `specialists`. `load(String serviceId)` consulta los especialistas que ofrecen el servicio indicado. |

Todos extienden `BaseViewModel`, no importan `supabase_flutter`, no dependen de `BuildContext` y normalizan excepciones con `setFailed(e)` (`AppException`).

---

## 3. Repositorios reutilizados y método nuevo

- **Reutilizados sin modificar firmas existentes:**
  - `OrganizationRepository.getCurrent()`
  - `ServiceRepository.getCategories()` y `ServiceRepository.getServices({String? categoryId})`
  - `SpecialistRepository.getSpecialists({String? query})`
- **Método nuevo agregado:**
  - Contrato en `lib/features/specialists/domain/repositories/specialist_repository.dart`:
    ```dart
    Future<List<Specialist>> getSpecialistsByService(String serviceId);
    ```
  - Implementación en `lib/features/specialists/data/repositories/specialist_repository_impl.dart`:
    Ejecuta bajo `_api.guard` una consulta a `specialist_services` filtrada por `service_id`, retorna `[]` de inmediato si no existen vínculos, y en caso contrario consulta la vista `specialist_overview` con `.inFilter('id', ids).eq('is_active', true).order('display_name')` mapeando con `SpecialistModel.fromJson`.

---

## 4. Decisiones técnicas clave

1. **`context.go(...)` en lugar de `push` al cambiar entre ramas del shell:**  
   `HomePage` vive en la rama 0 (`/`) de `StatefulShellRoute.indexedStack`, mientras que `SpecialistsPage` (`/specialists`) y `SpecialistDetailPage` (`/specialists/:id`) pertenecen a la rama 1. Usar `context.go(AppRoutes.specialists)` y `context.go(AppRoutes.specialistDetail(s.id))` hace que `go_router` cambie la rama activa del `NavigationBar` correctamente y mantenga el historial de la rama destino para que el botón atrás del sistema funcione sin salir de la aplicación.

2. **Captura de `GoRouter.of(context)` antes de `Navigator.pop()` en `ServiceSpecialistsSheet`:**  
   Al tocar un especialista dentro de la hoja modal se captura `final router = GoRouter.of(context);` antes de ejecutar `Navigator.of(context).pop()`, y luego se llama a `router.push(AppRoutes.book(s.id, serviceId: service.id))`. De este modo se evita usar un `BuildContext` desmontado tras cerrar el `BottomSheet` y se preserva la ruta padre (`/specialists`) debajo de la pantalla de reserva.

3. **Auto-provisión de `ServicesTab` frente a conservación de `SpecialistListViewModel` del router en `_SpecialistsTab`:**  
   En `app_router.dart` (archivo congelado), la ruta `/specialists` ya provee e inicializa `SpecialistListViewModel` sobre `SpecialistsPage`. Para no crear un proveedor duplicado ni tocar el router, `_SpecialistsTab` consume ese `SpecialistListViewModel` mediante `context.watch<SpecialistListViewModel>()`, mientras que `ServicesTab`, `ServiceSpecialistsSheet` y `HomePage` auto-proveyen sus propios ViewModels internamente con `ChangeNotifierProvider`.

---

## 5. Pruebas unitarias (`mocktail`)

- `test/features/home/home_view_model_test.dart`
- `test/features/services/service_list_view_model_test.dart`
- `test/features/services/service_specialists_view_model_test.dart`

---

## 6. Evidencias visuales (QA)

> Adjuntar las capturas de pantalla tomadas en dispositivo físico/emulador verificando los 4 estados de `AsyncStateView` (incluida prueba en modo avión).

1. **Estado de carga (`ViewStatus.loading`):**
   - `<!-- TODO: Adjuntar captura de Home / Especialistas y servicios cargando -->`
2. **Estado con datos (`ViewStatus.data`):**
   - `<!-- TODO: Adjuntar captura de Home (hero, categorías, hasta 4 servicios, hasta 5 especialistas) -->`
   - `<!-- TODO: Adjuntar captura de Pestaña "Por servicios" con chips de categoría y hoja ServiceSpecialistsSheet -->`
3. **Estado vacío (`ViewStatus.empty`):**
   - `<!-- TODO: Adjuntar captura de categoría sin servicios ("No hay servicios en esta categoría.") -->`
   - `<!-- TODO: Adjuntar captura de servicio sin especialistas ("Aún no hay especialistas para este servicio.") -->`
4. **Estado de error con Reintentar (`ViewStatus.error`):**
   - `<!-- TODO: Adjuntar captura en modo avión mostrando mensaje "Sin conexión…" y botón Reintentar -->`
