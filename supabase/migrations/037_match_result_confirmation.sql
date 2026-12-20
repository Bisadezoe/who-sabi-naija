-- Build 077: player-submitted match scores with opponent confirmation.
alter table public.naija_championship_matches
  add column if not exists scheduled_at timestamptz,
  add column if not exists proposed_winner_id uuid references auth.users(id),
  add column if not exists player_one_score integer,
  add column if not exists player_two_score integer,
  add column if not exists submitted_by uuid references auth.users(id),
  add column if not exists submitted_at timestamptz,
  add column if not exists confirmed_at timestamptz;
alter table public.naija_championship_matches drop constraint if exists naija_championship_matches_status_check;
alter table public.naija_championship_matches add constraint naija_championship_matches_status_check check(status in ('pending','awaiting_confirmation','disputed','completed'));

create or replace function public.submit_naija_championship_result(p_match_id uuid,p_player_one_score integer,p_player_two_score integer)
returns void language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_m public.naija_championship_matches%rowtype;
begin
 if v_uid is null then raise exception 'Sign in required'; end if;
 if p_player_one_score is null or p_player_two_score is null or p_player_one_score<0 or p_player_two_score<0 or p_player_one_score=p_player_two_score then raise exception 'Enter valid scores; tied matches require a replay'; end if;
 select * into v_m from public.naija_championship_matches where id=p_match_id for update;
 if not found or v_uid not in (v_m.player_one_id,v_m.player_two_id) then raise exception 'Only a match participant can submit a result'; end if;
 if v_m.status<>'pending' then raise exception 'This match is not awaiting a result'; end if;
 update public.naija_championship_matches set player_one_score=p_player_one_score,player_two_score=p_player_two_score,proposed_winner_id=case when p_player_one_score>p_player_two_score then player_one_id else player_two_id end,submitted_by=v_uid,submitted_at=now(),status='awaiting_confirmation' where id=p_match_id;
end $$;

create or replace function public.confirm_naija_championship_result(p_match_id uuid,p_accept boolean)
returns text language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_m public.naija_championship_matches%rowtype; v_result text;
begin
 if v_uid is null then raise exception 'Sign in required'; end if;
 select * into v_m from public.naija_championship_matches where id=p_match_id for update;
 if not found or v_m.status<>'awaiting_confirmation' then raise exception 'No result is awaiting confirmation'; end if;
 if v_uid not in (v_m.player_one_id,v_m.player_two_id) or v_uid=v_m.submitted_by then raise exception 'Only the opposing player can confirm this result'; end if;
 if p_accept then
   update public.naija_championship_matches set status='pending',confirmed_at=now() where id=p_match_id;
   v_result:=public.record_naija_championship_winner(p_match_id,v_m.proposed_winner_id);
   return 'Result confirmed. '||v_result;
 else
   update public.naija_championship_matches set status='disputed' where id=p_match_id;
   return 'Result disputed. Contact the tournament host for review.';
 end if;
end $$;

create or replace function public.schedule_naija_championship_match(p_match_id uuid,p_scheduled_at timestamptz)
returns void language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_tournament uuid;
begin
 if v_uid is null then raise exception 'Sign in required'; end if;
 if p_scheduled_at<now()+interval '5 minutes' or p_scheduled_at>now()+interval '30 days' then raise exception 'Choose a match time between five minutes and 30 days from now'; end if;
 select tournament_id into v_tournament from public.naija_championship_matches where id=p_match_id;
 if not found or not exists(select 1 from public.naija_tournaments where id=v_tournament and host_id=v_uid and status='in_progress') then raise exception 'Only the tournament host can schedule this match'; end if;
 update public.naija_championship_matches set scheduled_at=p_scheduled_at where id=p_match_id and status='pending';
 if not found then raise exception 'Only pending matches can be scheduled'; end if;
end $$;

revoke all on function public.submit_naija_championship_result(uuid,integer,integer),public.confirm_naija_championship_result(uuid,boolean),public.schedule_naija_championship_match(uuid,timestamptz) from public,anon;
grant execute on function public.submit_naija_championship_result(uuid,integer,integer),public.confirm_naija_championship_result(uuid,boolean),public.schedule_naija_championship_match(uuid,timestamptz) to authenticated;
