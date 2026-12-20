-- Build 063: shared chapter completion and rewards for active adventure parties.
-- Run after migrations 001-022.
create table if not exists public.naija_quest_party_missions (
  party_id uuid not null references public.naija_quest_parties(id) on delete cascade,
  mission_key text not null references public.naija_quest_missions(mission_key) on delete cascade,
  completed_by uuid not null references auth.users(id) on delete cascade,
  completed_at timestamptz not null default now(),
  xp_per_player integer not null check (xp_per_player >= 0),
  primary key (party_id, mission_key)
);
alter table public.naija_quest_party_missions enable row level security;
drop policy if exists quest_party_missions_member_read on public.naija_quest_party_missions;
create policy quest_party_missions_member_read on public.naija_quest_party_missions
 for select to authenticated using (public.is_naija_quest_party_member(party_id));
revoke all on public.naija_quest_party_missions from anon, authenticated;
grant select on public.naija_quest_party_missions to authenticated;

create or replace function public.submit_naija_quest_party_mission(p_mission_key text,p_answer text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare
 v_user uuid:=auth.uid(); v_party uuid; v_mission public.naija_quest_missions%rowtype;
 v_correct text; v_previous text; v_count integer; v_member record;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select party_id into v_party from public.naija_quest_party_members where user_id=v_user;
 if v_party is null then raise exception 'Join an adventure party first'; end if;
 perform 1 from public.naija_quest_parties where id=v_party and status in ('open','in_adventure') for update;
 select * into v_mission from public.naija_quest_missions where mission_key=p_mission_key;
 if not found then raise exception 'Quest mission not found'; end if;
 if exists(select 1 from public.naija_quest_party_missions where party_id=v_party and mission_key=p_mission_key) then
   raise exception 'Your party has already completed this chapter';
 end if;
 if v_mission.chapter_order>1 then
   select mission_key into v_previous from public.naija_quest_missions where chapter_order=v_mission.chapter_order-1;
   if v_previous is not null and not exists(select 1 from public.naija_quest_party_missions where party_id=v_party and mission_key=v_previous) then
     raise exception 'Your party must complete the previous chapter first';
   end if;
 end if;
 select lower(trim(correct_answer)) into v_correct from public.naija_quest_answers where mission_key=p_mission_key;
 if lower(trim(coalesce(p_answer,''))) <> v_correct then
   return jsonb_build_object('correct',false,'message','Not quite. Your party can try again.');
 end if;
 insert into public.naija_quest_party_missions(party_id,mission_key,completed_by,xp_per_player)
 values(v_party,p_mission_key,v_user,v_mission.reward_xp);
 for v_member in select user_id from public.naija_quest_party_members where party_id=v_party loop
   insert into public.player_quest_progress(user_id,mission_key,xp_awarded)
   values(v_member.user_id,p_mission_key,v_mission.reward_xp) on conflict(user_id,mission_key) do nothing;
   get diagnostics v_count = row_count;
   if v_count=1 then
     insert into public.player_quest_collectibles(user_id,collectible_key)
     values(v_member.user_id,v_mission.collectible_key) on conflict do nothing;
     update public.profiles set total_xp=total_xp+v_mission.reward_xp,updated_at=now() where id=v_member.user_id;
   end if;
 end loop;
 return jsonb_build_object('correct',true,'message','Chapter cleared by your party! Rewards have been distributed.','xp_per_player',v_mission.reward_xp,'collectible',v_mission.collectible_name);
end; $$;
revoke all on function public.submit_naija_quest_party_mission(text,text) from public,anon;
grant execute on function public.submit_naija_quest_party_mission(text,text) to authenticated;

do $$ begin
 if exists(select 1 from pg_publication where pubname='supabase_realtime') and not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='naija_quest_party_missions') then
  alter publication supabase_realtime add table public.naija_quest_party_missions;
 end if;
end $$;
