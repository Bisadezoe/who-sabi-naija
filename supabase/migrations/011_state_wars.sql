-- Build 049: State Wars and national state rankings.
-- Run after migrations 001-010 in Supabase SQL Editor.

alter table public.profiles add column if not exists state_name text;
alter table public.profiles add column if not exists state_changed_at timestamptz;

alter table public.profiles drop constraint if exists profiles_state_name_check;
alter table public.profiles add constraint profiles_state_name_check check (
  state_name is null or state_name = any (array[
    'Abia','Adamawa','Akwa Ibom','Anambra','Bauchi','Bayelsa','Benue','Borno',
    'Cross River','Delta','Ebonyi','Edo','Ekiti','Enugu','Federal Capital Territory',
    'Gombe','Imo','Jigawa','Kaduna','Kano','Katsina','Kebbi','Kogi','Kwara',
    'Lagos','Nasarawa','Niger','Ogun','Ondo','Osun','Oyo','Plateau','Rivers',
    'Sokoto','Taraba','Yobe','Zamfara'
  ]::text[])
);

create index if not exists profiles_state_xp_idx
  on public.profiles(state_name, total_xp desc, wins desc)
  where state_name is not null;

-- State assignment is performed through this RPC; profile progression remains protected.
create or replace function public.set_my_naija_state(p_state_name text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_state text := trim(coalesce(p_state_name,''));
  v_current_state text;
  v_changed_at timestamptz;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  if v_state not in (
    'Abia','Adamawa','Akwa Ibom','Anambra','Bauchi','Bayelsa','Benue','Borno',
    'Cross River','Delta','Ebonyi','Edo','Ekiti','Enugu','Federal Capital Territory',
    'Gombe','Imo','Jigawa','Kaduna','Kano','Katsina','Kebbi','Kogi','Kwara',
    'Lagos','Nasarawa','Niger','Ogun','Ondo','Osun','Oyo','Plateau','Rivers',
    'Sokoto','Taraba','Yobe','Zamfara'
  ) then raise exception 'Select a valid Nigerian state or the FCT'; end if;
  select state_name,state_changed_at into v_current_state,v_changed_at
    from public.profiles where id=v_user for update;
  if not found then raise exception 'Player profile not found'; end if;
  if v_current_state is not null and v_current_state <> v_state
     and v_changed_at is not null and v_changed_at > now() - interval '30 days' then
    raise exception 'State affiliation can only be changed once every 30 days';
  end if;
  update public.profiles set state_name=v_state, state_changed_at=case
    when v_current_state is distinct from v_state then now() else state_changed_at end,
    updated_at=now() where id=v_user;
end; $$;

create or replace function public.get_naija_state_wars()
returns table(
  state_name text, player_count bigint, total_xp bigint,
  total_wins bigint, total_matches bigint, state_rank bigint
)
language sql stable security definer set search_path = '' as $$
  with totals as (
    select p.state_name, count(*)::bigint as player_count,
      coalesce(sum(p.total_xp),0)::bigint as total_xp,
      coalesce(sum(p.wins),0)::bigint as total_wins,
      coalesce(sum(p.games_played),0)::bigint as total_matches
    from public.profiles p where p.state_name is not null
    group by p.state_name
  )
  select t.state_name,t.player_count,t.total_xp,t.total_wins,t.total_matches,
    rank() over(order by t.total_xp desc,t.total_wins desc,t.player_count desc,t.state_name asc)::bigint
  from totals t order by t.total_xp desc,t.total_wins desc,t.player_count desc,t.state_name asc;
$$;

create or replace function public.get_naija_state_players(p_state_name text)
returns table(
  player_id uuid, display_name text, total_xp integer,
  wins integer, games_played integer, player_rank bigint
)
language sql stable security definer set search_path = '' as $$
  select p.id,p.display_name,p.total_xp,p.wins,p.games_played,
    row_number() over(order by p.total_xp desc,p.wins desc,p.games_played desc,p.display_name asc)::bigint
  from public.profiles p
  where p.state_name = p_state_name
  order by p.total_xp desc,p.wins desc,p.games_played desc,p.display_name asc
  limit 100;
$$;

revoke all on function public.set_my_naija_state(text) from public;
revoke all on function public.get_naija_state_wars() from public;
revoke all on function public.get_naija_state_players(text) from public;
grant execute on function public.set_my_naija_state(text) to authenticated;
grant execute on function public.get_naija_state_wars() to authenticated;
grant execute on function public.get_naija_state_players(text) to authenticated;
