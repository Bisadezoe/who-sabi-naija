-- NAIJA PLAY Build 047: secure career mission claims and automatic achievements.
-- Run after migrations 001–008 in the Supabase SQL Editor.

create table if not exists public.naija_achievement_catalog (
  achievement_key text primary key,
  title text not null,
  description text not null,
  icon text not null default '✦',
  sort_order integer not null default 0
);

insert into public.naija_achievement_catalog(achievement_key,title,description,icon,sort_order) values
 ('first_match','First Steps','Complete your first multiplayer match.','✦',10),
 ('five_matches','Battle Tested','Complete five multiplayer matches.','⚔',20),
 ('ten_matches','Known in the Arena','Complete ten multiplayer matches.','◈',30),
 ('first_win','First Victory','Win your first multiplayer match.','♛',40),
 ('ten_wins','Winner''s Circle','Earn ten multiplayer wins.','🏆',50),
 ('one_thousand_xp','Rising Force','Earn 1,000 total XP.','⚡',60)
on conflict(achievement_key) do update set title=excluded.title,description=excluded.description,icon=excluded.icon,sort_order=excluded.sort_order;

create table if not exists public.player_achievements (
  user_id uuid not null references auth.users(id) on delete cascade,
  achievement_key text not null references public.naija_achievement_catalog(achievement_key) on delete cascade,
  unlocked_at timestamptz not null default now(),
  primary key(user_id,achievement_key)
);

create table if not exists public.player_mission_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  mission_key text not null,
  xp_awarded integer not null check (xp_awarded > 0),
  claimed_at timestamptz not null default now(),
  primary key(user_id,mission_key),
  constraint player_mission_claims_key_check check (mission_key in ('first-match','five-matches','three-wins','ten-matches'))
);

alter table public.naija_achievement_catalog enable row level security;
alter table public.player_achievements enable row level security;
alter table public.player_mission_claims enable row level security;

drop policy if exists "Authenticated users can view achievement catalog" on public.naija_achievement_catalog;
create policy "Authenticated users can view achievement catalog" on public.naija_achievement_catalog
 for select to authenticated using (true);
drop policy if exists "Players can view their achievements" on public.player_achievements;
create policy "Players can view their achievements" on public.player_achievements
 for select to authenticated using (user_id=auth.uid());
drop policy if exists "Players can view their mission claims" on public.player_mission_claims;
create policy "Players can view their mission claims" on public.player_mission_claims
 for select to authenticated using (user_id=auth.uid());

revoke all on public.naija_achievement_catalog,public.player_achievements,public.player_mission_claims from anon,authenticated;
grant select on public.naija_achievement_catalog,public.player_achievements,public.player_mission_claims to authenticated;

-- Do not allow browser clients to edit competitive totals directly.
revoke update on public.profiles from authenticated;
grant update(display_name,avatar_url,bio) on public.profiles to authenticated;

create or replace function public.unlock_naija_achievements()
returns trigger
language plpgsql
security definer
set search_path=''
as $$
begin
  if new.games_played >= 1 then
    insert into public.player_achievements(user_id,achievement_key) values(new.id,'first_match') on conflict do nothing;
  end if;
  if new.games_played >= 5 then
    insert into public.player_achievements(user_id,achievement_key) values(new.id,'five_matches') on conflict do nothing;
  end if;
  if new.games_played >= 10 then
    insert into public.player_achievements(user_id,achievement_key) values(new.id,'ten_matches') on conflict do nothing;
  end if;
  if new.wins >= 1 then
    insert into public.player_achievements(user_id,achievement_key) values(new.id,'first_win') on conflict do nothing;
  end if;
  if new.wins >= 10 then
    insert into public.player_achievements(user_id,achievement_key) values(new.id,'ten_wins') on conflict do nothing;
  end if;
  if new.total_xp >= 1000 then
    insert into public.player_achievements(user_id,achievement_key) values(new.id,'one_thousand_xp') on conflict do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_unlock_naija_achievements on public.profiles;
create trigger profiles_unlock_naija_achievements
after insert or update of total_xp,games_played,wins on public.profiles
for each row execute function public.unlock_naija_achievements();

-- Existing profiles are evaluated once so historical progress is not lost.
insert into public.player_achievements(user_id,achievement_key)
select p.id,a.achievement_key
from public.profiles p
cross join lateral (values
 ('first_match',p.games_played>=1),
 ('five_matches',p.games_played>=5),
 ('ten_matches',p.games_played>=10),
 ('first_win',p.wins>=1),
 ('ten_wins',p.wins>=10),
 ('one_thousand_xp',p.total_xp>=1000)
) as a(achievement_key,earned)
where a.earned
on conflict do nothing;

create or replace function public.claim_naija_mission(p_mission_key text)
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
  v_user uuid:=auth.uid();
  v_games integer;
  v_wins integer;
  v_target integer;
  v_reward integer;
  v_title text;
  v_claimed integer;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  select games_played,wins into v_games,v_wins
  from public.profiles where id=v_user for update;
  if not found then raise exception 'Player profile not found'; end if;

  case p_mission_key
    when 'first-match' then v_target:=1; v_reward:=100; v_title:='First Steps';
      if v_games<v_target then raise exception 'Complete your first match before claiming this reward'; end if;
    when 'five-matches' then v_target:=5; v_reward:=250; v_title:='Battle Tested';
      if v_games<v_target then raise exception 'Complete five matches before claiming this reward'; end if;
    when 'three-wins' then v_target:=3; v_reward:=300; v_title:='Victory Run';
      if v_wins<v_target then raise exception 'Earn three wins before claiming this reward'; end if;
    when 'ten-matches' then v_target:=10; v_reward:=500; v_title:='Known in the Arena';
      if v_games<v_target then raise exception 'Complete ten matches before claiming this reward'; end if;
    else raise exception 'Unknown mission';
  end case;

  insert into public.player_mission_claims(user_id,mission_key,xp_awarded)
  values(v_user,p_mission_key,v_reward)
  on conflict(user_id,mission_key) do nothing;
  get diagnostics v_claimed=row_count;
  if v_claimed=0 then raise exception 'This mission reward has already been claimed'; end if;

  update public.profiles set total_xp=total_xp+v_reward,updated_at=now() where id=v_user;
  return jsonb_build_object('mission_key',p_mission_key,'title',v_title,'xp_awarded',v_reward,'claimed',true);
end;
$$;

revoke all on function public.claim_naija_mission(text) from public,anon;
grant execute on function public.claim_naija_mission(text) to authenticated;
revoke all on function public.unlock_naija_achievements() from public,anon,authenticated;
