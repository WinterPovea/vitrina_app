# Modelo de datos (Supabase / Postgres)

Script: `supabase/migrations/0001_init.sql` · datos demo: `supabase/seed.sql`. El script se probó en un Postgres real (triggers, RLS, RPC y restricción anti-solape).

```mermaid
erDiagram
  organizations ||--o{ profiles : tiene
  organizations ||--o{ categories : tiene
  organizations ||--o{ specialists : tiene
  organizations ||--o{ services : tiene
  categories ||--o{ services : clasifica
  specialists ||--o{ specialist_services : ofrece
  services ||--o{ specialist_services : "es ofrecido"
  specialists ||--o{ specialist_schedules : "horario semanal"
  profiles ||--o{ appointments : "reserva (cliente)"
  specialists ||--o{ appointments : atiende
  services ||--o{ appointments : contrata
  appointments ||--o| reviews : "origina"
  specialists ||--o{ reviews : recibe
```

**Entidades para la rúbrica:** maestras = `specialists` y `services`; transaccional = `appointments` (relacionada con ambas, más el cliente).

## Decisiones clave
- **Multi-organización:** toda tabla de negocio tiene `organization_id`; RLS aísla los datos por organización. Una organización nueva = una fila en `organizations` (+ su catálogo).
- **Roles** (`profiles.role`): `client` (por defecto), `specialist`, `admin`. El rol **no** lo elige la app: el trigger `handle_new_user` siempre crea `client`; un admin se asciende desde el panel de Supabase/SQL.
- **Reglas en la BD (no confiar en el cliente):** el trigger de `appointments` calcula `end_at`, fija el precio vigente, valida organización y que el especialista ofrezca el servicio; la restricción `no_double_booking` impide solapes (error `23P01` → "horario ya tomado").
- **Disponibilidad:** RPC `get_available_slots(p_specialist_id, p_service_id, p_date)` devuelve huecos cada 30 min dentro del horario semanal, descontando turnos activos.
- **Calificaciones:** vista `specialist_overview` (promedio y conteo). Una reseña solo se crea sobre un turno propio `completed` (trigger).
- **Zona horaria:** se guardan `timestamptz` en UTC; la app convierte con `toLocal()`. El horario del especialista se interpreta en `organizations.timezone`.

## Cambios al esquema
Crear `supabase/migrations/000N_<descripcion>.sql`, ejecutarlo en el SQL Editor y avisar al equipo. Nunca editar migraciones ya aplicadas.

## Migración `0002_staff_roles.sql` (Soporte Especialista y Admin)
Script: `supabase/migrations/0002_staff_roles.sql` (se aplica después de `0001_init.sql` y del seed).

- **Restricción de horarios (`no_overlapping_schedules`):** `EXCLUDE USING gist` sobre `(specialist_id, weekday, int4range(start_time, end_time, '[)'))` en `specialist_schedules`; impide rangos cruzados en el mismo día (código `23P01`, traducido en la app a *"Ese rango se cruza con otro del mismo día."*).
- **Triggers de integridad:**
  - `trg_specialists_before_update`: si `current_user_role() <> 'admin'`, bloquea (`42501`) cualquier intento de cambiar `is_active`, `profile_id` u `organization_id`.
  - `trg_appointments_before_update`: bloquea (`42501`) cambios sobre campos históricos (`organization_id`, `client_id`, `specialist_id`, `service_id`, `start_at`, `end_at`, `price_at_booking`) e impone la máquina de estados (`P0001`): `pending → confirmed | cancelled`, `confirmed → completed | cancelled`, y `completed | cancelled` como estados finales inmutables.
- **Políticas RLS para especialistas:**
  - `spec_self_update`: el especialista actualiza su propia fila en `specialists` dentro de su organización.
  - `specsvc_self`: el especialista gestiona sus registros en `specialist_services` (servicios ofrecidos y `price_override`).
  - `sched_self`: el especialista gestiona sus rangos en `specialist_schedules`.
  - `prof_staff_read`: el especialista puede leer nombre y teléfono (`profiles`) únicamente de los clientes que tienen turnos con él.
- **Funciones RPC de administración (`security definer`, solo `admin`):**
  - `admin_add_specialist(p_email, p_display_name, p_title, p_bio, p_avatar_url, p_phone, p_whatsapp, p_years_experience) returns public.specialists`: busca un usuario ya registrado en `auth.users` + `profiles` por correo, verifica misma organización y que no sea ya especialista, asciende `profiles.role` a `'specialist'` (sin degradar a `'admin'`) e inserta en `specialists`. Errores legibles (`P0001`) si el correo no existe, pertenece a otra organización o ya está vinculado.
  - `admin_set_specialist_active(p_specialist_id, p_active) returns void`: activa o desactiva el especialista en la organización y sincroniza `profiles.role` entre `'specialist'` y `'client'` (respetando `'admin'`).

## Crear un admin / especialista con login (demo)
```sql
-- 1. Primer administrador (una sola vez tras registrarse en la app):
update public.profiles set role = 'admin' where id = '<uuid del usuario>';

-- 2. Para especialistas, desde la sesión admin en la app usa "Agregar especialista"
--    con el correo de un usuario previamente registrado (RPC admin_add_specialist).
```
