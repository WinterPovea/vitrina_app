-- =====================================================================
-- 0002_staff_roles.sql — Soporte de roles Especialista y Admin
-- Ejecutar en: Supabase Dashboard > SQL Editor (después de 0001 y seed).
-- =====================================================================

-- ---------- 1. Evitar horarios solapados del especialista (error 23P01) ----------
alter table public.specialist_schedules
  add constraint no_overlapping_schedules exclude using gist (
    specialist_id with =,
    weekday with =,
    int4range(
      extract(epoch from start_time)::int,
      extract(epoch from end_time)::int,
      '[)'
    ) with &&
  );

-- ---------- 2. Proteger campos restringidos cuando edita el especialista ----------
create or replace function public.specialists_before_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if public.current_user_role() <> 'admin' then
    if new.is_active is distinct from old.is_active
       or new.profile_id is distinct from old.profile_id
       or new.organization_id is distinct from old.organization_id then
      raise exception 'No tienes permiso para modificar el estado o la vinculación de este perfil'
        using errcode = '42501';
    end if;
  end if;
  return new;
end $$;

create trigger trg_specialists_before_update
  before update on public.specialists
  for each row execute function public.specialists_before_update();

-- ---------- 3. Máquina de estados válida para turnos ----------
create or replace function public.appointments_before_update() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  -- Bloquear alteración de datos históricos del turno
  if new.organization_id is distinct from old.organization_id
     or new.client_id is distinct from old.client_id
     or new.specialist_id is distinct from old.specialist_id
     or new.service_id is distinct from old.service_id
     or new.start_at is distinct from old.start_at
     or new.end_at is distinct from old.end_at
     or new.price_at_booking is distinct from old.price_at_booking then
    raise exception 'No se pueden modificar los datos base de un turno ya creado'
      using errcode = '42501';
  end if;

  if new.status is distinct from old.status then
    if old.status in ('completed', 'cancelled') then
      raise exception 'Un turno finalizado o cancelado no puede cambiar de estado'
        using errcode = 'P0001';
    end if;

    if old.status = 'pending' and new.status not in ('confirmed', 'cancelled') then
      raise exception 'Transición de estado no permitida (pendiente solo pasa a confirmado o cancelado)'
        using errcode = 'P0001';
    end if;

    if old.status = 'confirmed' and new.status not in ('completed', 'cancelled') then
      raise exception 'Transición de estado no permitida (confirmado solo pasa a completado o cancelado)'
        using errcode = 'P0001';
    end if;
  end if;

  return new;
end $$;

create trigger trg_appointments_before_update
  before update on public.appointments
  for each row execute function public.appointments_before_update();

-- ---------- 4. Políticas RLS adicionales para Especialistas ----------

-- El especialista puede editar su propio perfil profesional
create policy spec_self_update on public.specialists for update to authenticated
  using (profile_id = auth.uid() and organization_id = public.current_org_id())
  with check (profile_id = auth.uid() and organization_id = public.current_org_id());

-- El especialista puede gestionar los servicios que ofrece y sus precios propios
create policy specsvc_self on public.specialist_services for all to authenticated
  using (exists (
    select 1 from public.specialists s
    where s.id = specialist_id
      and s.profile_id = auth.uid()
      and s.organization_id = public.current_org_id()
  ))
  with check (exists (
    select 1 from public.specialists s
    where s.id = specialist_id
      and s.profile_id = auth.uid()
      and s.organization_id = public.current_org_id()
  ));

-- El especialista puede gestionar su propio horario semanal
create policy sched_self on public.specialist_schedules for all to authenticated
  using (exists (
    select 1 from public.specialists s
    where s.id = specialist_id
      and s.profile_id = auth.uid()
      and s.organization_id = public.current_org_id()
  ))
  with check (exists (
    select 1 from public.specialists s
    where s.id = specialist_id
      and s.profile_id = auth.uid()
      and s.organization_id = public.current_org_id()
  ));

-- El especialista puede leer nombre y teléfono de los clientes que tienen turnos con él
create policy prof_staff_read on public.profiles for select to authenticated
  using (
    organization_id = public.current_org_id()
    and exists (
      select 1 from public.appointments a
      join public.specialists s on s.id = a.specialist_id
      where a.client_id = profiles.id
        and s.profile_id = auth.uid()
    )
  );

-- ---------- 5. Funciones RPC para Administración ----------

-- Alta de especialista vinculando un usuario ya registrado por correo
create or replace function public.admin_add_specialist(
  p_email text,
  p_display_name text,
  p_title text default null,
  p_bio text default null,
  p_avatar_url text default null,
  p_phone text default null,
  p_whatsapp text default null,
  p_years_experience int default null
) returns public.specialists
language plpgsql security definer set search_path = public as $$
declare
  v_org uuid := public.current_org_id();
  v_user_id uuid;
  v_user_org uuid;
  v_created public.specialists;
begin
  if public.current_user_role() <> 'admin' then
    raise exception 'Solo un administrador puede agregar especialistas' using errcode = '42501';
  end if;

  if trim(coalesce(p_display_name, '')) = '' then
    raise exception 'El nombre visible del especialista es obligatorio' using errcode = 'P0001';
  end if;

  select u.id, p.organization_id into v_user_id, v_user_org
  from auth.users u
  join public.profiles p on p.id = u.id
  where lower(u.email) = lower(trim(coalesce(p_email, '')))
  limit 1;

  if v_user_id is null then
    raise exception 'No existe un usuario registrado con ese correo. Debe crear su cuenta en la app primero.'
      using errcode = 'P0001';
  end if;

  if v_user_org <> v_org then
    raise exception 'Ese usuario pertenece a otra organización' using errcode = 'P0001';
  end if;

  if exists (select 1 from public.specialists where profile_id = v_user_id) then
    raise exception 'Ese usuario ya es especialista' using errcode = 'P0001';
  end if;

  update public.profiles
  set role = 'specialist'
  where id = v_user_id and role <> 'admin';

  insert into public.specialists (
    organization_id, profile_id, display_name, title, bio,
    avatar_url, phone, whatsapp, years_experience, is_active
  )
  values (
    v_org, v_user_id, trim(p_display_name), nullif(trim(p_title), ''), nullif(trim(p_bio), ''),
    nullif(trim(p_avatar_url), ''), nullif(trim(p_phone), ''), nullif(trim(p_whatsapp), ''),
    p_years_experience, true
  )
  returning * into v_created;

  return v_created;
end $$;

-- Activar o desactivar especialista y sincronizar el rol de su cuenta
create or replace function public.admin_set_specialist_active(
  p_specialist_id uuid,
  p_active boolean
) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_org uuid := public.current_org_id();
  v_profile_id uuid;
begin
  if public.current_user_role() <> 'admin' then
    raise exception 'Solo un administrador puede cambiar el estado de un especialista' using errcode = '42501';
  end if;

  update public.specialists
  set is_active = p_active
  where id = p_specialist_id and organization_id = v_org
  returning profile_id into v_profile_id;

  if not found then
    raise exception 'Especialista no encontrado en tu organización' using errcode = 'P0001';
  end if;

  if v_profile_id is not null then
    update public.profiles
    set role = case when p_active then 'specialist'::public.user_role else 'client'::public.user_role end
    where id = v_profile_id and role <> 'admin';
  end if;
end $$;

grant execute on function public.admin_add_specialist(text, text, text, text, text, text, text, int) to authenticated;
grant execute on function public.admin_set_specialist_active(uuid, boolean) to authenticated;