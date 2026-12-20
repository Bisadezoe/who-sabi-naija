-- Build 068: State teams and National Esports League standings.
create table if not exists public.naija_league_teams (
 id uuid primary key default gen_random_uuid(),
 state_name text not null unique,
 team_name text not null check (char_length(trim(team_name)) between 3 and 40),
 captain_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now()
);
create table if not exists public.naija_league_members (
 team_id uuid not null references public.naija_league_teams(id) on delete cascade,
 player_id uuid not null references auth.users(id) on delete cascade,
 role text not null default 'member' check (role in ('captain','member')),
 joined_at timestamptz not null default now(),
 primary key(team_id,player_id), unique(player_id)
);
alter table public.naija_league_teams enable row level security;
alter table public.naija_league_members enable row level security;
revoke all on public.naija_league_teams, public.naija_league_members from anon, authenticated;
grant select on public.naija_league_teams, public.naija_league_members to authenticated;
drop policy if exists naija_league_teams_read on public.naija_league_teams;
create policy naija_league_teams_read on public.naija_league_teams for select to authenticated using (true);
drop policy if exists naija_league_members_read on public.naija_league_members;
create policy naija_league_members_read on public.naija_league_members for select to authenticated using (true);

create or replace function public.create_naija_league_team(p_team_name text)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_state text; v_team uuid;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select state_name into v_state from public.profiles where id=v_user;
 if v_state is null then raise exception 'Choose your state in State Wars first'; end if;
 if exists(select 1 from public.naija_league_members where player_id=v_user) then raise exception 'You already belong to a league team'; end if;
 insert into public.naija_league_teams(state_name,team_name,captain_id) values(v_state,trim(p_team_name),v_user) returning id into v_team;
 insert into public.naija_league_members(team_id,player_id,role) values(v_team,v_user,'captain');
 return v_team;
end; $$;
create or replace function public.join_naija_league_team(p_team_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_state text; v_team_state text;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select state_name into v_state from public.profiles where id=v_user;
 select state_name into v_team_state from public.naija_league_teams where id=p_team_id;
 if v_state is null or v_team_state is null or v_state<>v_team_state then raise exception 'You can only join a team representing your selected state'; end if;
 if exists(select 1 from public.naija_league_members where player_id=v_user) then raise exception 'You already belong to a league team'; end if;
 insert into public.naija_league_members(team_id,player_id) values(p_team_id,v_user);
end; $$;
create or replace function public.get_naija_league_standings()
returns table(team_id uuid,state_name text,team_name text,captain_id uuid,member_count bigint,total_xp bigint,total_wins bigint,league_rank bigint)
language sql stable security definer set search_path='' as $$
 select t.id,t.state_name,t.team_name,t.captain_id,count(m.player_id)::bigint,
 coalesce(sum(p.total_xp),0)::bigint,coalesce(sum(p.wins),0)::bigint,
 rank() over(order by coalesce(sum(p.total_xp),0) desc,coalesce(sum(p.wins),0) desc,t.state_name)::bigint
 from public.naija_league_teams t left join public.naija_league_members m on m.team_id=t.id
 left join public.profiles p on p.id=m.player_id
 group by t.id,t.state_name,t.team_name,t.captain_id
 order by coalesce(sum(p.total_xp),0) desc,coalesce(sum(p.wins),0) desc,t.state_name;
$$;
revoke all on function public.create_naija_league_team(text) from public;
revoke all on function public.join_naija_league_team(uuid) from public;
revoke all on function public.get_naija_league_standings() from public;
grant execute on function public.create_naija_league_team(text) to authenticated;
grant execute on function public.join_naija_league_team(uuid) to authenticated;
grant execute on function public.get_naija_league_standings() to authenticated;
