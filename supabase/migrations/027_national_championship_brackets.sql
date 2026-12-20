-- Build 067: host-controlled single-elimination championship brackets.
create table if not exists public.naija_championship_matches (
 id uuid primary key default gen_random_uuid(),
 tournament_id uuid not null references public.naija_tournaments(id) on delete cascade,
 round_number integer not null check (round_number >= 1),
 match_number integer not null check (match_number >= 1),
 player_one_id uuid not null references auth.users(id) on delete cascade,
 player_two_id uuid not null references auth.users(id) on delete cascade,
 winner_id uuid references auth.users(id) on delete set null,
 status text not null default 'pending' check(status in ('pending','completed')),
 created_at timestamptz not null default now(),
 completed_at timestamptz,
 unique(tournament_id,round_number,match_number),
 check(player_one_id <> player_two_id),
 check(winner_id is null or winner_id in (player_one_id,player_two_id))
);
create index if not exists naija_championship_matches_tournament_idx on public.naija_championship_matches(tournament_id,round_number,match_number);
alter table public.naija_championship_matches enable row level security;
revoke all on public.naija_championship_matches from anon,authenticated;
grant select on public.naija_championship_matches to authenticated;
drop policy if exists naija_championship_matches_read on public.naija_championship_matches;
create policy naija_championship_matches_read on public.naija_championship_matches for select to authenticated using (true);

create or replace function public.launch_naija_championship(p_tournament_id uuid)
returns integer language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_t public.naija_tournaments%rowtype; v_players uuid[]; v_count integer; i integer; v_round integer:=1;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_t from public.naija_tournaments where id=p_tournament_id for update;
 if not found or v_t.host_id<>v_user then raise exception 'Only the tournament host can launch the championship'; end if;
 if v_t.status<>'registration' then raise exception 'This tournament is no longer accepting a bracket'; end if;
 select array_agg(player_id order by random()) into v_players from public.naija_tournament_players where tournament_id=p_tournament_id;
 v_count:=coalesce(array_length(v_players,1),0);
 if v_count<2 then raise exception 'At least two registered players are required'; end if;
 if (v_count & (v_count-1))<>0 then raise exception 'The number of registered players must be 2, 4, 8, 16, 32 or 64. Registration must be adjusted before launch'; end if;
 for i in 1..v_count by 2 loop
  insert into public.naija_championship_matches(tournament_id,round_number,match_number,player_one_id,player_two_id)
  values(p_tournament_id,v_round,(i+1)/2,v_players[i],v_players[i+1]);
 end loop;
 update public.naija_tournaments set status='in_progress' where id=p_tournament_id;
 return v_count;
end; $$;

create or replace function public.record_naija_championship_winner(p_match_id uuid,p_winner_id uuid)
returns text language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_m public.naija_championship_matches%rowtype; v_t public.naija_tournaments%rowtype; v_round_count integer; v_pending integer; v_winners uuid[]; v_i integer; v_next_round integer; v_final_count integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_m from public.naija_championship_matches where id=p_match_id for update;
 if not found then raise exception 'Match not found'; end if;
 select * into v_t from public.naija_tournaments where id=v_m.tournament_id for update;
 if v_t.host_id<>v_user then raise exception 'Only the tournament host can record results'; end if;
 if v_m.status<>'pending' then raise exception 'This match has already been completed'; end if;
 if p_winner_id not in (v_m.player_one_id,v_m.player_two_id) then raise exception 'Winner must be one of the two players in this match'; end if;
 update public.naija_championship_matches set winner_id=p_winner_id,status='completed',completed_at=now() where id=p_match_id;
 select count(*) into v_pending from public.naija_championship_matches where tournament_id=v_m.tournament_id and round_number=v_m.round_number and status='pending';
 if v_pending>0 then return 'Result recorded. Waiting for the other matches in this round.'; end if;
 select array_agg(winner_id order by match_number) into v_winners from public.naija_championship_matches where tournament_id=v_m.tournament_id and round_number=v_m.round_number;
 if coalesce(array_length(v_winners,1),0)=1 then
  update public.naija_tournaments set status='completed' where id=v_m.tournament_id;
  return 'Championship completed. The champion has been decided.';
 end if;
 v_next_round:=v_m.round_number+1;
 for v_i in 1..array_length(v_winners,1) by 2 loop
  insert into public.naija_championship_matches(tournament_id,round_number,match_number,player_one_id,player_two_id)
  values(v_m.tournament_id,v_next_round,(v_i+1)/2,v_winners[v_i],v_winners[v_i+1]);
 end loop;
 return 'Round completed. The next round has been generated.';
end; $$;
revoke all on function public.launch_naija_championship(uuid),public.record_naija_championship_winner(uuid,uuid) from public,anon;
grant execute on function public.launch_naija_championship(uuid),public.record_naija_championship_winner(uuid,uuid) to authenticated;
