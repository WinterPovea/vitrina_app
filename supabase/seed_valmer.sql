-- =====================================================================
-- seed_valmer.sql — Datos reales de Valmer Nails Studio sobre ORG_ID ...0001
-- Ejecutar en: Supabase Dashboard > SQL Editor.
--
-- Reutiliza los UUIDs base de `supabase/seed.sql` (organización ...0001,
-- categorías 1000...0001/2, especialistas 2000...0001/2 y servicios
-- 3000...0001/2/3) para mantener compatibilidad total con todas las
-- ramas, env/dev.json y turnos existentes.
-- =====================================================================

-- 1. Organización principal: Valmer Nails Studio
insert into public.organizations (id, name, tagline, logo_url, whatsapp, currency, timezone)
values (
  '00000000-0000-0000-0000-000000000001',
  'Valmer Nails Studio',
  'Especialistas en técnica y cuidado de manos y pies',
  null, -- Si es null, la app muestra automáticamente el logo transparente en assets/branding/valmer_logo.png
  '593999999999',
  'USD',
  'America/Guayaquil'
)
on conflict (id) do update set
  name = excluded.name,
  tagline = excluded.tagline,
  whatsapp = excluded.whatsapp,
  currency = excluded.currency,
  timezone = excluded.timezone;

-- 2. Categorías: Manos y Pies
insert into public.categories (id, organization_id, name, sort_order) values
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001', 'Manos', 1),
  ('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001', 'Pies', 2)
on conflict (id) do update set
  name = excluded.name,
  sort_order = excluded.sort_order;

-- 3. Especialistas de Valmer Nails Studio
insert into public.specialists (id, organization_id, display_name, title, bio, years_experience, phone, whatsapp, is_active) values
  (
    '20000000-0000-0000-0000-000000000001',
    '00000000-0000-0000-0000-000000000001',
    'Valeria Mendoza',
    'Especialista Principal · Valmer Nails Studio',
    'Especialista en Dual System, Rubber, Builder Gel y Polygel para manos y pies.',
    5,
    '+593999999999',
    '593999999999',
    true
  ),
  (
    '20000000-0000-0000-0000-000000000002',
    '00000000-0000-0000-0000-000000000001',
    'Camila Vera',
    'Técnica Especialista · Manos y Pies',
    'Enfocada en Semipermanente, Rubber y Builder con acabados duraderos.',
    3,
    '+593999999998',
    '593999999998',
    true
  )
on conflict (id) do update set
  display_name = excluded.display_name,
  title = excluded.title,
  bio = excluded.bio,
  years_experience = excluded.years_experience,
  phone = excluded.phone,
  whatsapp = excluded.whatsapp,
  is_active = excluded.is_active;

-- 4. Servicios reales en Manos y Pies (reutiliza 3000...0001/2/3 y agrega 0004..0012)
insert into public.services (id, organization_id, category_id, name, description, duration_minutes, price, is_active) values
  -- Manos
  ('30000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Dual System (Manos)', 'Construcción y extensión de precisión con sistema dual en manos.', 90, 35.00, true),
  ('30000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Semipermanente (Manos)', 'Esmaltado semipermanente de alto brillo y larga duración en manos.', 60, 18.00, true),
  ('30000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Rubber (Manos)', 'Nivelación y refuerzo flexible con base rubber en manos.', 75, 25.00, true),
  ('30000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Builder Gel (Manos)', 'Refuerzo estructural y moldeado con builder gel en manos.', 90, 30.00, true),
  ('30000000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Builder (Manos)', 'Estructura técnica con builder para máxima durabilidad en manos.', 90, 32.00, true),
  ('30000000-0000-0000-0000-000000000006', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'Polygel (Manos)', 'Esculpido ligero y resistente en polygel para manos.', 90, 35.00, true),
  -- Pies
  ('30000000-0000-0000-0000-000000000007', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'Dual System (Pies)', 'Aplicación y reconstrucción con sistema dual en pies.', 75, 30.00, true),
  ('30000000-0000-0000-0000-000000000008', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'Semipermanente (Pies)', 'Esmaltado semipermanente limpio y duradero en pies.', 45, 18.00, true),
  ('30000000-0000-0000-0000-000000000009', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'Rubber (Pies)', 'Nivelación y refuerzo protector con base rubber en pies.', 60, 22.00, true),
  ('30000000-0000-0000-0000-000000000010', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'Builder Gel (Pies)', 'Refuerzo con builder gel y acabado natural en pies.', 75, 28.00, true),
  ('30000000-0000-0000-0000-000000000011', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'Builder (Pies)', 'Técnica builder de refuerzo y acabado limpio en pies.', 75, 28.00, true),
  ('30000000-0000-0000-0000-000000000012', '00000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002', 'Polygel (Pies)', 'Reconstrucción y moldeado en polygel para pies.', 75, 30.00, true)
on conflict (id) do update set
  category_id = excluded.category_id,
  name = excluded.name,
  description = excluded.description,
  duration_minutes = excluded.duration_minutes,
  price = excluded.price,
  is_active = excluded.is_active;

-- 5. Relación especialista ↔ servicios (ambas ofrecen los 12 servicios; Valeria con tarifa propia en Semipermanente Manos)
insert into public.specialist_services (specialist_id, service_id, price_override)
select '20000000-0000-0000-0000-000000000001', id,
       case when id = '30000000-0000-0000-0000-000000000002' then 22.00 else null end
from public.services
where organization_id = '00000000-0000-0000-0000-000000000001'
on conflict (specialist_id, service_id) do update set
  price_override = excluded.price_override;

insert into public.specialist_services (specialist_id, service_id, price_override)
select '20000000-0000-0000-0000-000000000002', id, null
from public.services
where organization_id = '00000000-0000-0000-0000-000000000001'
on conflict (specialist_id, service_id) do nothing;

-- 6. Horarios semanales (lunes a sábado 09:00–18:00)
delete from public.specialist_schedules
where specialist_id in (
  '20000000-0000-0000-0000-000000000001',
  '20000000-0000-0000-0000-000000000002'
);

insert into public.specialist_schedules (specialist_id, weekday, start_time, end_time)
select s.id, d, '09:00', '18:00'
from public.specialists s, generate_series(1, 6) d
where s.organization_id = '00000000-0000-0000-0000-000000000001';

-- =====================================================================
-- 7. VINCULAR USUARIO TRABAJADOR PARA PRUEBAS (ejecutar aparte)
-- =====================================================================
-- Registra una cuenta desde Sign Up en la app (con ORG_ID ...0001),
-- copia su UUID en Supabase > Authentication > Users y ejecuta:
--
-- update public.profiles
--    set role = 'specialist'
--  where id = '<UUID_DEL_USUARIO_TRABAJADOR>';
--
-- update public.specialists
--    set profile_id = '<UUID_DEL_USUARIO_TRABAJADOR>'
--  where id = '20000000-0000-0000-0000-000000000001';
--
-- (Opcional) Si antes creaste la org temporal ...0002 y no tiene
-- perfiles asociados, puedes limpiarla con:
-- delete from public.organizations where id = '00000000-0000-0000-0000-000000000002';
-- =====================================================================
