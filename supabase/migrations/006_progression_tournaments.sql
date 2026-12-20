-- Build 010: player history and open tournaments. Run after migrations 001–005.
create table if not exists public.naija_tournaments (
 id uuid primary key default gen_random_uuid(),
 title text not null check (char_length(trim(title)) between 4 and 60),
 description text not null default '',
 game_slug text not null default 'who-sabi-naija',
 host_id uuid not null references auth.users(id) on delete cascade,
 status text not null default 'registration' check (status in ('registration','in_progress','completed','cancelled')),
 max_players integer not null default 16 check (max_players between 2 and 64),
 starts_at timestamptz not null,
 created_at timestamptz not null default now()
);
create table if not exists public.naija_tournament_players (
 tournament_id uuid not null references public.naija_tournaments(id) on delete cascade,
 player_id uuid not null references auth.users(id) on delete cascade,
 joined_at timestamptz not null default now(),
 primary key(tournament_id,player_id)
);
alter table public.naija_tournaments enable row level security;
alter table public.naija_tournament_players enable row level security;
revoke all on public.naija_tournaments,public.naija_tournament_players from anon,authenticated;
grant select on public.naija_tournaments,public.naija_tournament_players to authenticated;
drop policy if exists "Authenticated users can view tournaments" on public.naija_tournaments;
drop policy if exists "Authenticated users can view tournament entries" on public.naija_tournament_players;
create policy "Authenticated users can view tournaments" on public.naija_tournaments for select to authenticated using (true);
create policy "Authenticated users can view tournament entries" on public.naija_tournament_players for select to authenticated using (true);

create or replace function public.create_naija_tournament(p_title text,p_description text,p_max_players integer,p_starts_at timestamptz)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_id uuid;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if char_length(trim(coalesce(p_title,''))) not between 4 and 60 then raise exception 'Title must be 4–60 characters'; end if;
 if p_max_players not between 2 and 64 then raise exception 'Player limit must be 2–64'; end if;
 if p_starts_at < now()+interval '15 minutes' or p_starts_at > now()+interval '90 days' then raise exception 'Choose a start time at least 15 minutes from now and within 90 days'; end if;
 insert into public.naija_tournaments(title,description,host_id,max_players,starts_at)
 values(trim(p_title),left(coalesce(p_description,''),240),v_user,p_max_players,p_starts_at) returning id into v_id;
 insert into public.naija_tournament_players(tournament_id,player_id) values(v_id,v_user);
 return v_id;
end $$;

create or replace function public.join_naija_tournament(p_tournament_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_t public.naija_tournaments%rowtype; v_count integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_t from public.naija_tournaments where id=p_tournament_id for update;
 if not found or v_t.status<>'registration' then raise exception 'Registration is closed'; end if;
 if v_t.starts_at<=now() then raise exception 'Tournament has already started'; end if;
 select count(*) into v_count from public.naija_tournament_players where tournament_id=p_tournament_id;
 if v_count>=v_t.max_players then raise exception 'Tournament is full'; end if;
 insert into public.naija_tournament_players(tournament_id,player_id) values(p_tournament_id,v_user) on conflict do nothing;
end $$;

create or replace function public.cancel_naija_tournament(p_tournament_id uuid)
returns void language plpgsql security definer set search_path='' as $$
begin
 update public.naija_tournaments set status='cancelled' where id=p_tournament_id and host_id=auth.uid() and status='registration';
 if not found then raise exception 'Only the host can cancel an open tournament'; end if;
end $$;
revoke all on function public.create_naija_tournament(text,text,integer,timestamptz) from public,anon;
revoke all on function public.join_naija_tournament(uuid) from public,anon;
revoke all on function public.cancel_naija_tournament(uuid) from public,anon;
grant execute on function public.create_naija_tournament(text,text,integer,timestamptz) to authenticated;
grant execute on function public.join_naija_tournament(uuid) to authenticated;
grant execute on function public.cancel_naija_tournament(uuid) to authenticated;
create index if not exists naija_tournaments_status_start_idx on public.naija_tournaments(status,starts_at);
create index if not exists naija_tournament_players_player_idx on public.naija_tournament_players(player_id);

-- Let a player read their own completed result and the associated finished room.
drop policy if exists "Players can read own match results" on public.game_match_results;
create policy "Players can read own match results" on public.game_match_results
 for select to authenticated using (player_id=auth.uid());
drop policy if exists "Players can read own room membership history" on public.game_room_players;
create policy "Players can read own room membership history" on public.game_room_players
 for select to authenticated using (player_id=auth.uid());
drop policy if exists "Participants can view finished rooms" on public.game_rooms;
create policy "Participants can view finished rooms" on public.game_rooms
 for select to authenticated using (
   status='finished' and exists (
     select 1 from public.game_room_players gp
     where gp.room_id=id and gp.player_id=auth.uid()
   )
 );
