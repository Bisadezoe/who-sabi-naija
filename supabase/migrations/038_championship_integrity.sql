-- Build 078: evidence-backed championship disputes and audited admin resolution.
alter table public.naija_championship_matches
 add column if not exists evidence_url text,
 add column if not exists evidence_note text,
 add column if not exists dispute_reason text,
 add column if not exists disputed_by uuid references auth.users(id),
 add column if not exists reviewed_by uuid references auth.users(id),
 add column if not exists reviewed_at timestamptz,
 add column if not exists review_outcome text;
alter table public.naija_championship_matches drop constraint if exists naija_championship_matches_review_outcome_check;
alter table public.naija_championship_matches add constraint naija_championship_matches_review_outcome_check check(review_outcome is null or review_outcome in ('upheld','voided'));

create or replace function public.submit_naija_championship_evidence(p_match_id uuid,p_evidence_url text,p_note text default '')
returns void language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_m public.naija_championship_matches%rowtype;
begin
 if v_uid is null then raise exception 'Sign in required'; end if;
 if p_evidence_url !~* '^https://[^[:space:]]+$' or length(p_evidence_url)>1000 then raise exception 'Provide a valid HTTPS evidence link'; end if;
 if length(coalesce(p_note,''))>500 then raise exception 'Evidence note must be 500 characters or fewer'; end if;
 select * into v_m from public.naija_championship_matches where id=p_match_id for update;
 if not found or v_m.status not in ('awaiting_confirmation','disputed') then raise exception 'Evidence can only be attached to a reported or disputed match'; end if;
 if v_uid not in (v_m.player_one_id,v_m.player_two_id) then raise exception 'Only match participants can submit evidence'; end if;
 update public.naija_championship_matches set evidence_url=p_evidence_url,evidence_note=coalesce(p_note,'') where id=p_match_id;
end $$;

create or replace function public.dispute_naija_championship_result(p_match_id uuid,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_m public.naija_championship_matches%rowtype;
begin
 if v_uid is null then raise exception 'Sign in required'; end if;
 if length(trim(coalesce(p_reason,'')))<10 or length(p_reason)>500 then raise exception 'Explain the dispute in 10–500 characters'; end if;
 select * into v_m from public.naija_championship_matches where id=p_match_id for update;
 if not found or v_m.status<>'awaiting_confirmation' then raise exception 'Only a submitted result can be disputed'; end if;
 if v_uid not in (v_m.player_one_id,v_m.player_two_id) or v_uid=v_m.submitted_by then raise exception 'Only the opposing participant can dispute this result'; end if;
 update public.naija_championship_matches set status='disputed',disputed_by=v_uid,dispute_reason=trim(p_reason) where id=p_match_id;
end $$;

create or replace function public.get_naija_championship_dispute_queue()
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_result jsonb;
begin
 if coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Administrator access required'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',m.id,'tournament_id',m.tournament_id,'tournament_title',t.title,'round_number',m.round_number,'match_number',m.match_number,'player_one_id',m.player_one_id,'player_two_id',m.player_two_id,'player_one_score',m.player_one_score,'player_two_score',m.player_two_score,'proposed_winner_id',m.proposed_winner_id,'submitted_by',m.submitted_by,'disputed_by',m.disputed_by,'dispute_reason',m.dispute_reason,'evidence_url',m.evidence_url,'evidence_note',m.evidence_note) order by m.created_at), '[]'::jsonb) into v_result
 from public.naija_championship_matches m join public.naija_tournaments t on t.id=m.tournament_id where m.status='disputed';
 return v_result;
end $$;

create or replace function public.admin_review_naija_championship_dispute(p_match_id uuid,p_outcome text,p_note text default null)
returns void language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_m public.naija_championship_matches%rowtype; v_t public.naija_tournaments%rowtype; v_pending integer; v_winners uuid[]; v_i integer; v_next integer;
begin
 if v_uid is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Administrator access required'; end if;
 if p_outcome not in ('upheld','voided') then raise exception 'Invalid review outcome'; end if;
 select * into v_m from public.naija_championship_matches where id=p_match_id for update;
 if not found or v_m.status<>'disputed' then raise exception 'Disputed match not found'; end if;
 if p_outcome='voided' then
  update public.naija_championship_matches set status='pending',player_one_score=null,player_two_score=null,proposed_winner_id=null,submitted_by=null,submitted_at=null,confirmed_at=null,disputed_by=null,dispute_reason=null,evidence_url=null,evidence_note=null,reviewed_by=v_uid,reviewed_at=now(),review_outcome='voided' where id=p_match_id;
 else
  if v_m.proposed_winner_id is null or v_m.proposed_winner_id not in(v_m.player_one_id,v_m.player_two_id) then raise exception 'No valid proposed winner exists to uphold'; end if;
  update public.naija_championship_matches set status='completed',winner_id=proposed_winner_id,completed_at=now(),reviewed_by=v_uid,reviewed_at=now(),review_outcome='upheld' where id=p_match_id;
  select count(*) into v_pending from public.naija_championship_matches where tournament_id=v_m.tournament_id and round_number=v_m.round_number and status<>'completed';
  if v_pending=0 then
   select array_agg(winner_id order by match_number) into v_winners from public.naija_championship_matches where tournament_id=v_m.tournament_id and round_number=v_m.round_number;
   if coalesce(array_length(v_winners,1),0)=1 then update public.naija_tournaments set status='completed' where id=v_m.tournament_id;
   elsif coalesce(array_length(v_winners,1),0)>1 then
    v_next:=v_m.round_number+1;
    if not exists(select 1 from public.naija_championship_matches where tournament_id=v_m.tournament_id and round_number=v_next) then
     for v_i in 1..array_length(v_winners,1) by 2 loop
      insert into public.naija_championship_matches(tournament_id,round_number,match_number,player_one_id,player_two_id) values(v_m.tournament_id,v_next,(v_i+1)/2,v_winners[v_i],v_winners[v_i+1]);
     end loop;
    end if;
   end if;
  end if;
 end if;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details) values(v_uid,case when p_outcome='upheld' then 'championship_dispute_upheld' else 'championship_dispute_voided' end,p_match_id,jsonb_build_object('note',left(coalesce(p_note,''),1000),'outcome',p_outcome));
end $$;

revoke all on function public.submit_naija_championship_evidence(uuid,text,text),public.dispute_naija_championship_result(uuid,text),public.get_naija_championship_dispute_queue(),public.admin_review_naija_championship_dispute(uuid,text,text) from public,anon;
grant execute on function public.submit_naija_championship_evidence(uuid,text,text),public.dispute_naija_championship_result(uuid,text),public.get_naija_championship_dispute_queue(),public.admin_review_naija_championship_dispute(uuid,text,text) to authenticated;
-- Extend the existing audit action allow-list without weakening its other constraints.
alter table public.naija_admin_audit_log drop constraint if exists naija_admin_audit_log_action_check;
alter table public.naija_admin_audit_log add constraint naija_admin_audit_log_action_check check(action in ('dispute_upheld','dispute_voided','player_report_reviewed','player_report_dismissed','player_enforcement_issued','player_appeal_accepted','player_appeal_rejected','championship_dispute_upheld','championship_dispute_voided'));
