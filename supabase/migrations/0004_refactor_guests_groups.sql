-- =====================================================================
-- Refactorización de invitados y grupos
-- Permite inscribir invitados primero sin grupo, luego crear grupos/familias
-- Las mesas se pueden crear con personas con o sin grupos
-- =====================================================================

-- Hacer que group_id sea completamente opcional (nullable es verdad, pero lo dejamos explícito)
-- Ya estaba nullable, así que solo añadimos un índice adicional para búsquedas

-- Actualizar la tabla guests si es necesario (esta ya estaba bien diseñada)
-- Simplemente confirmar que group_id puede ser NULL
alter table public.guests
  alter column group_id drop not null;

-- Crear índice para búsquedas rápidas de invitados sin grupo
create index if not exists guests_no_group_idx on public.guests (id)
  where group_id is null;

-- Crear índice para búsquedas rápidas por lado
create index if not exists guests_side_idx on public.guests (side);

-- Crear función para obtener estadísticas de invitados
create or replace function public.get_guest_stats()
returns table (
  total_guests int,
  with_group int,
  without_group int,
  by_side jsonb
)
language sql
stable
security definer
set search_path = public
as $$
  select
    (select count(*) from public.guests where not is_plus_one),
    (select count(*) from public.guests where not is_plus_one and group_id is not null),
    (select count(*) from public.guests where not is_plus_one and group_id is null),
    jsonb_build_object(
      'novio', (select count(*) from public.guests where not is_plus_one and side = 'novio'),
      'novia', (select count(*) from public.guests where not is_plus_one and side = 'novia'),
      'comun', (select count(*) from public.guests where not is_plus_one and side = 'comun')
    );
$$;

-- Crear función para registrar un invitado sin grupo (inscripción inicial)
create or replace function public.register_guest_no_group(
  p_first_name text,
  p_last_name text default '',
  p_side text default 'comun',
  p_guest_type text default 'adulto',
  p_phone text default null,
  p_email text default null,
  p_notes text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_guest_id uuid;
begin
  if length(trim(coalesce(p_first_name, ''))) = 0 then
    raise exception 'El nombre del invitado es requerido.';
  end if;

  if p_side not in ('novio', 'novia', 'comun') then
    raise exception 'El lado debe ser: novio, novia o comun.';
  end if;

  if p_guest_type not in ('adulto', 'nino') then
    raise exception 'El tipo de invitado debe ser: adulto o nino.';
  end if;

  insert into public.guests (
    first_name, last_name, side, guest_type, phone, email, notes,
    group_id, table_id, plus_one_allowed, is_plus_one
  )
  values (
    left(trim(p_first_name), 120),
    left(trim(coalesce(p_last_name, '')), 120),
    p_side,
    p_guest_type,
    p_phone,
    p_email,
    p_notes,
    null,
    null,
    false,
    false
  )
  returning id into v_guest_id;

  return v_guest_id;
end;
$$;

-- Crear función para crear un grupo y mover invitados a él
create or replace function public.create_group_and_add_guests(
  p_group_name text,
  p_side text default 'comun',
  p_guest_ids uuid[] default null,
  p_notes text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_group_id uuid;
  v_guest_id uuid;
begin
  if length(trim(coalesce(p_group_name, ''))) = 0 then
    raise exception 'El nombre del grupo es requerido.';
  end if;

  if p_side not in ('novio', 'novia', 'comun') then
    raise exception 'El lado debe ser: novio, novia o comun.';
  end if;

  -- Crear el grupo
  insert into public.guest_groups (name, side, notes)
  values (
    left(trim(p_group_name), 255),
    p_side,
    p_notes
  )
  returning id into v_group_id;

  -- Añadir invitados al grupo si se proporcionan
  if p_guest_ids is not null and array_length(p_guest_ids, 1) > 0 then
    foreach v_guest_id in array p_guest_ids loop
      update public.guests
      set group_id = v_group_id
      where id = v_guest_id and not is_plus_one;
    end loop;
  end if;

  return v_group_id;
end;
$$;

-- Crear función para añadir invitados existentes a un grupo
create or replace function public.add_guests_to_group(
  p_group_id uuid,
  p_guest_ids uuid[]
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_updated int := 0;
  v_guest_id uuid;
begin
  if not exists (select 1 from public.guest_groups where id = p_group_id) then
    raise exception 'El grupo no existe.';
  end if;

  if p_guest_ids is null or array_length(p_guest_ids, 1) = 0 then
    raise exception 'Se debe proporcionar al menos un invitado.';
  end if;

  foreach v_guest_id in array p_guest_ids loop
    update public.guests
    set group_id = p_group_id
    where id = v_guest_id and not is_plus_one;
    
    if found then
      v_updated := v_updated + 1;
    end if;
  end loop;

  return v_updated;
end;
$$;

-- Crear función para remover invitados de un grupo
create or replace function public.remove_guests_from_group(
  p_guest_ids uuid[]
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_updated int := 0;
  v_guest_id uuid;
begin
  if p_guest_ids is null or array_length(p_guest_ids, 1) = 0 then
    raise exception 'Se debe proporcionar al menos un invitado.';
  end if;

  foreach v_guest_id in array p_guest_ids loop
    update public.guests
    set group_id = null
    where id = v_guest_id and not is_plus_one;
    
    if found then
      v_updated := v_updated + 1;
    end if;
  end loop;

  return v_updated;
end;
$$;

-- Crear función para obtener todos los invitados sin grupo
create or replace function public.get_ungrouped_guests()
returns table (
  guest_id uuid,
  full_name text,
  side text,
  guest_type text,
  phone text,
  email text,
  notes text,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select id, trim(first_name || ' ' || last_name), side, guest_type,
         phone, email, notes, created_at
  from public.guests
  where group_id is null and not is_plus_one
  order by first_name, last_name;
$$;

-- Crear función para obtener grupo con sus miembros
create or replace function public.get_group_with_members(p_group_id uuid)
returns table (
  group_id uuid,
  group_name text,
  side text,
  invite_code text,
  guest_id uuid,
  full_name text,
  guest_type text,
  phone text,
  email text,
  table_name text,
  responded boolean,
  attending boolean
)
language sql
stable
security definer
set search_path = public
as $$
  select
    gg.id,
    gg.name,
    gg.side,
    gg.invite_code,
    g.id,
    trim(g.first_name || ' ' || g.last_name),
    g.guest_type,
    g.phone,
    g.email,
    st.name,
    r.guest_id is not null,
    r.attending
  from public.guest_groups gg
  join public.guests g on g.group_id = gg.id and not g.is_plus_one
  left join public.seating_tables st on st.id = g.table_id
  left join public.rsvps r on r.guest_id = g.id
  where gg.id = p_group_id
  order by g.first_name, g.last_name;
$$;

-- Grant permisos a las nuevas funciones
revoke all on function public.get_guest_stats() from public;
revoke all on function public.register_guest_no_group(text, text, text, text, text, text, text) from public;
revoke all on function public.create_group_and_add_guests(text, text, uuid[], text) from public;
revoke all on function public.add_guests_to_group(uuid, uuid[]) from public;
revoke all on function public.remove_guests_from_group(uuid[]) from public;
revoke all on function public.get_ungrouped_guests() from public;
revoke all on function public.get_group_with_members(uuid) from public;

grant execute on function public.get_guest_stats() to authenticated;
grant execute on function public.register_guest_no_group(text, text, text, text, text, text, text) to authenticated;
grant execute on function public.create_group_and_add_guests(text, text, uuid[], text) to authenticated;
grant execute on function public.add_guests_to_group(uuid, uuid[]) to authenticated;
grant execute on function public.remove_guests_from_group(uuid[]) to authenticated;
grant execute on function public.get_ungrouped_guests() to authenticated;
grant execute on function public.get_group_with_members(uuid) to authenticated;
