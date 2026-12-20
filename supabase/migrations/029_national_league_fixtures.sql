-- Build 069: round-robin league fixtures with mutually confirmed results.
create table if not exists public.naija_league_seasons (
 id uuid primary key default gen_random_uuid(),
 season_name text not null,
 status text not null default 'active' check(status in ('active','completed')),
 created_at timestamptz not null default now()
);
create unique index if not exists naija_league_one_active_season on public.naija_league_seasons ((status)) where status='active';
create table if not exists public.naija_league_fixtures (
 id uuid primary key default gen_random_uuid(),
 season_id uuid not null references public.naija_league_seasons(id) on delete cascade,
 home_team_id uuid not null references public.naija_league_teams(id) on delete cascade,
 away_team_id uuid not null references public.naija_league_teams(id) on delete cascade,
 round_number integer not null check(round_number > 0),
 scheduled_at timestamptz not null,
 status text not null default 'scheduled' check(status in ('scheduled','awaiting_confirmation','completed')),
 proposed_winner_id uuid references public.naija_league_teams(id),
 submitted_by uuid references auth.users(id),
 confirmed_at timestamptz,
 created_at timestamptz not null default now(),
 check(home_team_id <> away_team_id),
 unique(season_id,home_team_id,away_team_id)
);
alter table public.naija_league_seasons enable row level security;
alter table public.naija_league_fixtures enable row level security;
revoke all on public.naija_league_seasons,public.naija_league_fixtures from anon,authenticated;
grant select on public.naija_league_seasons,public.naija_league_fixtures to authenticated;
drop policy if exists naija_league_seasons_read on public.naija_league_seasons;
create policy naija_league_seasons_read on public.naija_league_seasons for select to authenticated using(true);
drop policy if exists naija_league_fixtures_read on public.naija_league_fixtures;
create policy naija_league_fixtures_read on public.naija_league_fixtures for select to authenticated using(true);

create or replace function public.generate_naija_league_fixtures()
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_season uuid; v_count integer; v_round integer:=1; v_pair record;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if not exists(select 1 from public.naija_league_members where player_id=v_user and role='captain') then raise exception 'Only a state team captain can start the league schedule'; end if;
 select id into v_season from public.naija_league_seasons where status='active' limit 1;
 if v_season is not null then return v_season; end if;
 select count(*) into v_count from public.naija_league_teams;
 if v_count < 2 then raise exception 'At least two state teams are required'; end if;
 insert into public.naija_league_seasons(season_name) values('National League Season 01') returning id into v_season;
 for v_pair in
   select a.id as home_id,b.id as away_id,
     row_number() over(order by a.state_name,b.state_name) as rn
   from public.naija_league_teams a join public.naija_league_teams b on a.id<>b.id and a.id<b.id
 loop
   insert into public.naija_league_fixtures(season_id,home_team_id,away_team_id,round_number,scheduled_at)
   values(v_season,v_pair.home_id,v_pair.away_id,v_pair.rn::integer,now()+make_interval(days => v_pair.rn::integer * 7));
 end loop;
 return v_season;
end; $$;

create or replace function public.submit_naija_league_result(p_fixture_id uuid,p_winner_team_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_fixture public.naija_league_fixtures%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_fixture from public.naija_league_fixtures where id=p_fixture_id for update;
 if not found or v_fixture.status<>'scheduled' then raise exception 'Fixture is not available for result submission'; end if;
 if p_winner_team_id not in (v_fixture.home_team_id,v_fixture.away_team_id) then raise exception 'Winner must be one of the competing teams'; end if;
 if not exists(select 1 from public.naija_league_members where player_id=v_user and role='captain' and team_id in (v_fixture.home_team_id,v_fixture.away_team_id)) then raise exception 'Only a competing team captain can submit the result'; end if;
 update public.naija_league_fixtures set status='awaiting_confirmation',proposed_winner_id=p_winner_team_id,submitted_by=v_user where id=p_fixture_id;
end; $$;

create or replace function public.confirm_naija_league_result(p_fixture_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_fixture public.naija_league_fixtures%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_fixture from public.naija_league_fixtures where id=p_fixture_id for update;
 if not found or v_fixture.status<>'awaiting_confirmation' then raise exception 'No result is awaiting confirmation'; end if;
 if v_fixture.submitted_by=v_user then raise exception 'The opposing team captain must confirm this result'; end if;
 if not exists(select 1 from public.naija_league_members where player_id=v_user and role='captain' and team_id in (v_fixture.home_team_id,v_fixture.away_team_id)) then raise exception 'Only the opposing team captain can confirm'; end if;
 update public.naija_league_fixtures set status='completed',confirmed_at=now() where id=p_fixture_id;
end; $$;

create or replace function public.get_naija_league_table()
returns table(team_id uuid,state_name text,team_name text,played bigint,wins bigint,losses bigint,points bigint)
language sql stable security definer set search_path='' as $$
 select t.id,t.state_name,t.team_name,
 count(f.id) filter(where f.status='completed')::bigint,
 count(f.id) filter(where f.status='completed' and f.proposed_winner_id=t.id)::bigint,
 count(f.id) filter(where f.status='completed' and f.proposed_winner_id<>t.id)::bigint,
 (count(f.id) filter(where f.status='completed' and f.proposed_winner_id=t.id)*3)::bigint
 from public.naija_league_teams t
 left join public.naija_league_fixtures f on f.status='completed' and (f.home_team_id=t.id or f.away_team_id=t.id)
 group by t.id,t.state_name,t.team_name
 order by (count(f.id) filter(where f.status='completed' and f.proposed_winner_id=t.id)*3) desc,
 count(f.id) filter(where f.status='completed' and f.proposed_winner_id=t.id) desc,t.state_name;
$$;
revoke all on function public.generate_naija_league_fixtures() from public;
revoke all on function public.submit_naija_league_result(uuid,uuid) from public;
revoke all on function public.confirm_naija_league_result(uuid) from public;
revoke all on function public.get_naija_league_table() from public;
grant execute on function public.generate_naija_league_fixtures() to authenticated;
grant execute on function public.submit_naija_league_result(uuid,uuid) to authenticated;
grant execute on function public.confirm_naija_league_result(uuid) to authenticated;
grant execute on function public.get_naija_league_table() to authenticated;
