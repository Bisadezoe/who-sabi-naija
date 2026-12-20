-- NAIJA PLAY Build 052: secure daily login rewards and seasonal XP championships.
-- Run after migrations 001-011.

create table if not exists public.naija_seasons (
  id uuid primary key default gen_random_uuid(),
  season_number integer not null unique check (season_number > 0),
  title text not null,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  status text not null default 'scheduled' check (status in ('scheduled','active','completed')),
  created_at timestamptz not null default now(),
  check (ends_at > starts_at)
);

create unique index if not exists naija_one_active_season_idx
  on public.naija_seasons(status) where status='active';

insert into public.naija_seasons(season_number,title,starts_at,ends_at,status)
values (1,'The First Wave',now(),now()+interval '90 days','active')
on conflict (season_number) do nothing;

create table if not exists public.player_season_scores (
  season_id uuid not null references public.naija_seasons(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  season_xp bigint not null default 0 check (season_xp >= 0),
  updated_at timestamptz not null default now(),
  primary key(season_id,user_id)
);

create table if not exists public.player_daily_checkins (
  user_id uuid not null references auth.users(id) on delete cascade,
  checkin_date date not null,
  streak_day integer not null check (streak_day between 1 and 7),
  xp_awarded integer not null check (xp_awarded > 0),
  claimed_at timestamptz not null default now(),
  primary key(user_id,checkin_date)
);

alter table public.naija_seasons enable row level security;
alter table public.player_season_scores enable row level security;
alter table public.player_daily_checkins enable row level security;
drop policy if exists "Authenticated users read seasons" on public.naija_seasons;
create policy "Authenticated users read seasons" on public.naija_seasons for select to authenticated using (true);
drop policy if exists "Authenticated users read seasonal standings" on public.player_season_scores;
create policy "Authenticated users read seasonal standings" on public.player_season_scores for select to authenticated using (true);
drop policy if exists "Players read own checkins" on public.player_daily_checkins;
create policy "Players read own checkins" on public.player_daily_checkins for select to authenticated using (user_id=auth.uid());
revoke all on public.naija_seasons,public.player_season_scores,public.player_daily_checkins from anon,authenticated;
grant select on public.naija_seasons,public.player_season_scores,public.player_daily_checkins to authenticated;

-- Keep a seasonal XP ledger in step with trusted profile XP changes.
create or replace function public.track_naija_season_xp()
returns trigger language plpgsql security definer set search_path='' as $$
declare v_delta bigint; v_season uuid;
begin
  v_delta := greatest(coalesce(new.total_xp,0)-coalesce(old.total_xp,0),0);
  if v_delta > 0 then
    select id into v_season from public.naija_seasons
      where status='active' and now() between starts_at and ends_at
      order by starts_at desc limit 1;
    if v_season is not null then
      insert into public.player_season_scores(season_id,user_id,season_xp,updated_at)
      values(v_season,new.id,v_delta,now())
      on conflict(season_id,user_id) do update
        set season_xp=public.player_season_scores.season_xp+excluded.season_xp,updated_at=now();
    end if;
  end if;
  return new;
end; $$;
drop trigger if exists profiles_track_naija_season_xp on public.profiles;
create trigger profiles_track_naija_season_xp after update of total_xp on public.profiles
for each row execute function public.track_naija_season_xp();

-- Existing XP is seeded as the opening season baseline.
insert into public.player_season_scores(season_id,user_id,season_xp)
select s.id,p.id,p.total_xp from public.naija_seasons s cross join public.profiles p
where s.status='active' and now() between s.starts_at and s.ends_at
on conflict(season_id,user_id) do nothing;

create or replace function public.claim_naija_daily_checkin()
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  v_user uuid:=auth.uid(); v_today date:=(now() at time zone 'utc')::date;
  v_yesterday date:=((now() at time zone 'utc')::date-1);
  v_last date; v_streak integer; v_reward integer; v_inserted integer;
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  perform 1 from public.profiles where id=v_user for update;
  if not found then raise exception 'Player profile not found'; end if;
  select max(checkin_date) into v_last from public.player_daily_checkins where user_id=v_user;
  if v_last=v_today then raise exception 'Daily reward already claimed. Come back tomorrow'; end if;
  if v_last=v_yesterday then
    select streak_day into v_streak from public.player_daily_checkins
      where user_id=v_user and checkin_date=v_last;
    v_streak:=least(coalesce(v_streak,0)+1,7);
  else v_streak:=1; end if;
  v_reward:=case v_streak when 1 then 5 when 2 then 10 when 3 then 15 when 4 then 20 when 5 then 25 when 6 then 30 else 50 end;
  insert into public.player_daily_checkins(user_id,checkin_date,streak_day,xp_awarded)
  values(v_user,v_today,v_streak,v_reward) on conflict do nothing;
  get diagnostics v_inserted=row_count;
  if v_inserted=0 then raise exception 'Daily reward already claimed'; end if;
  update public.profiles set total_xp=total_xp+v_reward,updated_at=now() where id=v_user;
  return jsonb_build_object('claimed',true,'streak_day',v_streak,'xp_awarded',v_reward,'checkin_date',v_today);
end; $$;
revoke all on function public.claim_naija_daily_checkin() from public,anon;
grant execute on function public.claim_naija_daily_checkin() to authenticated;
revoke all on function public.track_naija_season_xp() from public,anon,authenticated;

create or replace function public.get_naija_season_leaderboard(p_season_id uuid)
returns table(player_id uuid,display_name text,season_xp bigint,player_rank bigint)
language sql stable security definer set search_path='' as $$
  select s.user_id,p.display_name,s.season_xp,
    row_number() over(order by s.season_xp desc,p.display_name asc)::bigint
  from public.player_season_scores s join public.profiles p on p.id=s.user_id
  where s.season_id=p_season_id
  order by s.season_xp desc,p.display_name asc limit 100;
$$;
revoke all on function public.get_naija_season_leaderboard(uuid) from public,anon;
grant execute on function public.get_naija_season_leaderboard(uuid) to authenticated;
