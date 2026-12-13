-- UNO REAL: Supabase room setup (safe to run more than once)
-- 1) Supabase Dashboard > Authentication > Providers > enable Anonymous Sign-Ins
-- 2) Run this entire file in SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.uno_rooms (
  id uuid primary key default gen_random_uuid(),
  code text unique not null,
  owner_id uuid not null,
  status text not null default 'waiting'
    check (status in ('waiting','playing','finished')),
  players jsonb not null default '[]'::jsonb,
  game_state jsonb,
  created_at timestamptz not null default now()
);

alter table public.uno_rooms enable row level security;

drop policy if exists "read room by code" on public.uno_rooms;
create policy "read room by code"
  on public.uno_rooms for select
  using (true);

grant usage on schema public to anon, authenticated;
grant select on public.uno_rooms to anon, authenticated;

-- Add the table to Realtime only when it is not already present.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'uno_rooms'
  ) then
    alter publication supabase_realtime add table public.uno_rooms;
  end if;
exception
  when undefined_object then
    raise notice 'Publication supabase_realtime is unavailable; enable Realtime for uno_rooms in Dashboard.';
end $$;

create or replace function public.uno_create_room(p_name text, p_user uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  c text;
  r public.uno_rooms;
  safe_name text;
  attempts integer := 0;
begin
  if auth.uid() is null or auth.uid() is distinct from p_user then
    raise exception 'เซสชันผู้เล่นไม่ถูกต้อง กรุณารีเฟรชแล้วลองใหม่';
  end if;

  safe_name := left(trim(coalesce(p_name, '')), 18);
  if safe_name = '' then
    raise exception 'กรุณากรอกชื่อผู้เล่น';
  end if;

  loop
    attempts := attempts + 1;
    c := upper(substr(encode(gen_random_bytes(5), 'hex'), 1, 6));
    begin
      insert into public.uno_rooms(code, owner_id, players)
      values (
        c,
        p_user,
        jsonb_build_array(jsonb_build_object(
          'user_id', p_user,
          'display_name', safe_name
        ))
      )
      returning * into r;
      exit;
    exception when unique_violation then
      if attempts >= 5 then
        raise exception 'สร้างรหัสห้องไม่สำเร็จ กรุณาลองอีกครั้ง';
      end if;
    end;
  end loop;

  return jsonb_build_object('code', r.code, 'user_id', p_user);
end;
$$;

create or replace function public.uno_join_room(p_code text, p_name text, p_user uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  r public.uno_rooms;
  safe_name text;
begin
  if auth.uid() is null or auth.uid() is distinct from p_user then
    raise exception 'เซสชันผู้เล่นไม่ถูกต้อง กรุณารีเฟรชแล้วลองใหม่';
  end if;

  safe_name := left(trim(coalesce(p_name, '')), 18);
  if safe_name = '' then
    raise exception 'กรุณากรอกชื่อผู้เล่น';
  end if;

  select * into r
  from public.uno_rooms
  where code = upper(trim(p_code))
  for update;

  if not found then raise exception 'ไม่พบห้องนี้'; end if;
  if r.status <> 'waiting' then raise exception 'เกมเริ่มไปแล้ว'; end if;
  if jsonb_array_length(r.players) >= 4 then raise exception 'ห้องเต็มแล้ว'; end if;

  if not exists (
    select 1
    from jsonb_array_elements(r.players) x
    where x->>'user_id' = p_user::text
  ) then
    update public.uno_rooms
    set players = players || jsonb_build_array(jsonb_build_object(
      'user_id', p_user,
      'display_name', safe_name
    ))
    where id = r.id;
  end if;

  return jsonb_build_object('code', r.code, 'user_id', p_user);
end;
$$;

-- Online play is intentionally fail-closed until the trusted game engine is installed.
create or replace function public.uno_start_room(p_code text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  r public.uno_rooms;
  n integer;
begin
  select * into r
  from public.uno_rooms
  where code = upper(trim(p_code))
  for update;

  if not found then raise exception 'ไม่พบห้องนี้'; end if;
  if r.owner_id <> auth.uid() then raise exception 'เฉพาะเจ้าของห้องเท่านั้น'; end if;

  n := jsonb_array_length(r.players);
  if n < 2 or n > 4 then raise exception 'ต้องมีผู้เล่น 2-4 คน'; end if;

  raise exception 'ระบบเกมออนไลน์ยังติดตั้งไม่ครบ ขณะนี้สร้างห้องและเข้าร่วมห้องได้แล้ว';
end;
$$;

create or replace function public.uno_game_action(
  p_code text,
  p_action text,
  p_payload jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  raise exception 'ระบบเกมออนไลน์ยังไม่พร้อมเล่น กรุณารอการติดตั้ง Game Engine';
end;
$$;

grant execute on function public.uno_create_room(text, uuid) to anon, authenticated;
grant execute on function public.uno_join_room(text, text, uuid) to anon, authenticated;
grant execute on function public.uno_start_room(text) to anon, authenticated;
grant execute on function public.uno_game_action(text, text, jsonb) to anon, authenticated;
