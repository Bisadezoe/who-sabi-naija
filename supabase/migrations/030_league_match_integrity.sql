-- Build 070: evidence, disputes, and privileged match review for league fixtures.
alter table public.naija_league_fixtures drop constraint if exists naija_league_fixtures_status_check;
alter table public.naija_league_fixtures add constraint naija_league_fixtures_status_check
 check(status in ('scheduled','awaiting_confirmation','disputed','completed'));
alter table public.naija_league_fixtures
 add column if not exists result_note text,
 add column if not exists evidence_url text,
 add column if not exists disputed_by uuid references auth.users(id),
 add column if not exists dispute_reason text,
 add column if not exists reviewed_by uuid references auth.users(id),
 add column if not exists reviewed_at timestamptz,
 add column if not exists review_outcome text check(review_outcome in ('upheld','voided'));

create table if not exists public.naija_league_match_reports (
 id uuid primary key default gen_random_uuid(),
 fixture_id uuid not null references public.naija_league_fixtures(id) on delete cascade,
 submitted_by uuid not null references auth.users(id),
 evidence_url text not null,
 note text not null default '',
 created_at timestamptz not null default now()
);
alter table public.naija_league_match_reports enable row level security;
revoke all on public.naija_league_match_reports from anon, authenticated;
grant select on public.naija_league_match_reports to authenticated;
create policy naija_league_match_reports_read on public.naija_league_match_reports for select to authenticated using (
 exists(select 1 from public.naija_league_fixtures f join public.naija_league_members m on m.team_id in (f.home_team_id,f.away_team_id) where f.id=fixture_id and m.player_id=auth.uid())
);

create or replace function public.submit_naija_league_match_evidence(p_fixture_id uuid,p_evidence_url text,p_note text default '')
returns uuid language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_fixture public.naija_league_fixtures%rowtype; v_id uuid;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if p_evidence_url !~* '^https://[^[:space:]]+$' or length(p_evidence_url)>1000 then raise exception 'Provide a valid HTTPS evidence link'; end if;
 if length(coalesce(p_note,''))>500 then raise exception 'Evidence note must be 500 characters or fewer'; end if;
 select * into v_fixture from public.naija_league_fixtures where id=p_fixture_id for update;
 if not found or v_fixture.status not in ('awaiting_confirmation','disputed') then raise exception 'Evidence can only be added to a reported or disputed match'; end if;
 if not exists(select 1 from public.naija_league_members where player_id=v_user and role='captain' and team_id in (v_fixture.home_team_id,v_fixture.away_team_id)) then raise exception 'Only a competing captain can submit evidence'; end if;
 insert into public.naija_league_match_reports(fixture_id,submitted_by,evidence_url,note) values(p_fixture_id,v_user,p_evidence_url,coalesce(p_note,'')) returning id into v_id;
 update public.naija_league_fixtures set evidence_url=p_evidence_url,result_note=coalesce(p_note,'') where id=p_fixture_id;
 return v_id;
end; $$;

create or replace function public.dispute_naija_league_result(p_fixture_id uuid,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_fixture public.naija_league_fixtures%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 if length(trim(coalesce(p_reason,'')))<10 or length(p_reason)>500 then raise exception 'Explain the dispute in 10–500 characters'; end if;
 select * into v_fixture from public.naija_league_fixtures where id=p_fixture_id for update;
 if not found or v_fixture.status<>'awaiting_confirmation' then raise exception 'Only a pending result can be disputed'; end if;
 if v_fixture.submitted_by=v_user then raise exception 'The submitting captain cannot dispute their own report'; end if;
 if not exists(select 1 from public.naija_league_members where player_id=v_user and role='captain' and team_id in (v_fixture.home_team_id,v_fixture.away_team_id)) then raise exception 'Only the opposing team captain can dispute'; end if;
 update public.naija_league_fixtures set status='disputed',disputed_by=v_user,dispute_reason=trim(p_reason) where id=p_fixture_id;
end; $$;

create or replace function public.review_naija_league_dispute(p_fixture_id uuid,p_outcome text)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_fixture public.naija_league_fixtures%rowtype;
begin
 if v_user is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'League administrator access required'; end if;
 if p_outcome not in ('upheld','voided') then raise exception 'Outcome must be upheld or voided'; end if;
 select * into v_fixture from public.naija_league_fixtures where id=p_fixture_id for update;
 if not found or v_fixture.status<>'disputed' then raise exception 'No disputed fixture found'; end if;
 if p_outcome='upheld' then
  update public.naija_league_fixtures set status='completed',confirmed_at=now(),reviewed_by=v_user,reviewed_at=now(),review_outcome='upheld' where id=p_fixture_id;
 else
  update public.naija_league_fixtures set status='scheduled',proposed_winner_id=null,submitted_by=null,confirmed_at=null,disputed_by=null,dispute_reason=null,evidence_url=null,result_note=null,reviewed_by=v_user,reviewed_at=now(),review_outcome='voided' where id=p_fixture_id;
 end if;
end; $$;

revoke all on function public.submit_naija_league_match_evidence(uuid,text,text) from public;
revoke all on function public.dispute_naija_league_result(uuid,text) from public;
revoke all on function public.review_naija_league_dispute(uuid,text) from public;
grant execute on function public.submit_naija_league_match_evidence(uuid,text,text) to authenticated;
grant execute on function public.dispute_naija_league_result(uuid,text) to authenticated;
grant execute on function public.review_naija_league_dispute(uuid,text) to authenticated;
