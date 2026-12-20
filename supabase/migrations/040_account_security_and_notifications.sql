-- Build 079: Account security events, notification audit log, and solo-to-leaderboard sync.
-- Run AFTER 001-039 migrations. Safe to re-run.

create table if not exists public.account_security_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  event_type text not null check (event_type in ('account_created', 'email_confirmed', 'password_reset', 'solo_sync')),
  detail text not null default '',
  created_at timestamptz not null default now()
);

create index if not exists account_security_events_user_created_idx
  on public.account_security_events (user_id, created_at desc);

alter table public.account_security_events enable row level security;

revoke all on public.account_security_events from anon, authenticated;
grant select on public.account_security_events to authenticated;

drop policy if exists "Users can view their own security events" on public.account_security_events;
create policy "Users can view their own security events"
  on public.account_security_events for select to authenticated
  using (auth.uid() = user_id);

-- Server-authoritative Solo Arena XP sync so mobile & web solo rounds update the leaderboard.
create or replace function public.record_solo_quiz_result(p_correct integer, p_total integer)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_last_sync timestamptz;
  v_xp integer;
  v_new_total_xp integer;
  v_new_games integer;
begin
  if v_user is null then
    raise exception 'Authentication required';
  end if;

  if p_total is null or p_total < 1 or p_total > 20 then
    raise exception 'Invalid question count';
  end if;

  if p_correct is null or p_correct < 0 or p_correct > p_total then
    raise exception 'Invalid score';
  end if;

  -- Prevent rapid replay/spam submissions (minimum 15s between solo syncs).
  select max(created_at) into v_last_sync
  from public.account_security_events
  where user_id = v_user and event_type = 'solo_sync';

  if v_last_sync is not null and v_last_sync > now() - interval '15 seconds' then
    raise exception 'Please wait a few seconds before submitting another round';
  end if;

  v_xp := (p_correct * 10) + 25;

  update public.profiles
  set
    total_xp = coalesce(total_xp, 0) + v_xp,
    games_played = coalesce(games_played, 0) + 1,
    updated_at = now()
  where id = v_user
  returning total_xp, games_played into v_new_total_xp, v_new_games;

  insert into public.account_security_events (user_id, event_type, detail)
  values (v_user, 'solo_sync', format('Solo quiz %s/%s (+%s XP)', p_correct, p_total, v_xp));

  return jsonb_build_object(
    'xp_earned', v_xp,
    'total_xp', coalesce(v_new_total_xp, v_xp),
    'games_played', coalesce(v_new_games, 1)
  );
end;
$$;

revoke all on function public.record_solo_quiz_result(integer, integer) from public;
grant execute on function public.record_solo_quiz_result(integer, integer) to authenticated;
