-- Build 007: database-backed multiplayer lobby and public leaderboard.
-- Run after migrations 001 and 002 in the Supabase SQL Editor.

create table if not exists public.game_rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z0-9]{6}$'),
  host_id uuid not null references auth.users(id) on delete cascade,
  game_slug text not null default 'who-sabi-naija',
  status text not null default 'waiting' check (status in ('waiting','playing','finished','cancelled')),
  max_players integer not null default 4 check (max_players between 2 and 8),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.game_room_players (
  room_id uuid not null references public.game_rooms(id) on delete cascade,
  player_id uuid not null references auth.users(id) on delete cascade,
  joined_at timestamptz not null default now(),
  is_ready boolean not null default false,
  primary key (room_id, player_id)
);

create index if not exists game_rooms_waiting_idx on public.game_rooms(status, created_at desc);
create index if not exists game_room_players_player_idx on public.game_room_players(player_id);

alter table public.game_rooms enable row level security;
alter table public.game_room_players enable row level security;

drop policy if exists "Anyone can view waiting rooms" on public.game_rooms;
create policy "Anyone can view waiting rooms" on public.game_rooms
  for select to authenticated using (status in ('waiting','playing') or host_id = auth.uid());

drop policy if exists "Players can view room membership" on public.game_room_players;
create policy "Players can view active room membership" on public.game_room_players
  for select to authenticated using (
    exists (select 1 from public.game_rooms r where r.id=room_id and r.status in ('waiting','playing'))
  );

revoke all on public.game_rooms from anon, authenticated;
revoke all on public.game_room_players from anon, authenticated;
grant select on public.game_rooms, public.game_room_players to authenticated;

create or replace function public.create_game_room(p_max_players integer default 4)
returns table(room_code text)
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid(); v_code text; v_room uuid;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  if p_max_players < 2 or p_max_players > 8 then raise exception 'Room size must be 2 to 8'; end if;
  if exists (select 1 from public.game_room_players rp join public.game_rooms r on r.id=rp.room_id where rp.player_id=v_user and r.status='waiting') then
    raise exception 'You are already in a waiting room';
  end if;
  loop
    v_code := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 6));
    exit when not exists (select 1 from public.game_rooms r where r.code=v_code);
  end loop;
  insert into public.game_rooms(code,host_id,max_players) values(v_code,v_user,p_max_players) returning id into v_room;
  insert into public.game_room_players(room_id,player_id) values(v_room,v_user);
  return query select v_code;
end; $$;

create or replace function public.join_game_room(p_code text)
returns table(room_code text)
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid(); v_room public.game_rooms%rowtype; v_count integer;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  select * into v_room from public.game_rooms where code=upper(trim(p_code)) for update;
  if not found or v_room.status <> 'waiting' then raise exception 'Room not found or no longer accepting players'; end if;
  select count(*) into v_count from public.game_room_players where room_id=v_room.id;
  if v_count >= v_room.max_players then raise exception 'This room is full'; end if;
  insert into public.game_room_players(room_id,player_id) values(v_room.id,v_user) on conflict do nothing;
  return query select v_room.code;
end; $$;

create or replace function public.leave_game_room(p_code text)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid(); v_room public.game_rooms%rowtype;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  select * into v_room from public.game_rooms where code=upper(trim(p_code)) for update;
  if not found then return; end if;
  delete from public.game_room_players where room_id=v_room.id and player_id=v_user;
  if v_room.host_id=v_user or not exists(select 1 from public.game_room_players where room_id=v_room.id) then
    update public.game_rooms set status='cancelled',updated_at=now() where id=v_room.id;
  end if;
end; $$;

revoke all on function public.create_game_room(integer) from public;
revoke all on function public.join_game_room(text) from public;
revoke all on function public.leave_game_room(text) from public;
grant execute on function public.create_game_room(integer) to authenticated;
grant execute on function public.join_game_room(text) to authenticated;
grant execute on function public.leave_game_room(text) to authenticated;

do $$ begin
  alter publication supabase_realtime add table public.game_rooms;
exception when duplicate_object then null; when undefined_object then null; end $$;
