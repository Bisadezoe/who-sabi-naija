-- Build 071: administrator-only operations overview and dispute queue.
create or replace function public.get_naija_admin_overview()
returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare v_result jsonb;
begin
 if auth.uid() is null or coalesce(auth.jwt()->'app_metadata'->>'role','') <> 'admin' then
  raise exception 'Platform administrator access required';
 end if;
 select jsonb_build_object(
  'teams', (select count(*) from public.naija_league_teams),
  'members', (select count(*) from public.naija_league_members),
  'fixtures', (select count(*) from public.naija_league_fixtures),
  'disputed', (select count(*) from public.naija_league_fixtures where status='disputed'),
  'pending', (select count(*) from public.naija_league_fixtures where status='awaiting_confirmation'),
  'completed', (select count(*) from public.naija_league_fixtures where status='completed'),
  'disputes', coalesce((select jsonb_agg(jsonb_build_object(
    'id',f.id,'round_number',f.round_number,'scheduled_at',f.scheduled_at,
    'home_team',h.team_name,'home_state',h.state_name,
    'away_team',a.team_name,'away_state',a.state_name,
    'reason',f.dispute_reason,'evidence_url',f.evidence_url,'result_note',f.result_note,
    'proposed_winner',w.team_name,'created_at',f.created_at
  ) order by f.created_at asc) from public.naija_league_fixtures f
    join public.naija_league_teams h on h.id=f.home_team_id
    join public.naija_league_teams a on a.id=f.away_team_id
    left join public.naija_league_teams w on w.id=f.proposed_winner_id
    where f.status='disputed'), '[]'::jsonb)
 ) into v_result;
 return v_result;
end; $$;

revoke all on function public.get_naija_admin_overview() from public, anon;
grant execute on function public.get_naija_admin_overview() to authenticated;

-- Let administrators inspect submitted evidence; ordinary visibility remains team-scoped.
drop policy if exists naija_league_match_reports_admin_read on public.naija_league_match_reports;
create policy naija_league_match_reports_admin_read
on public.naija_league_match_reports for select to authenticated
using (coalesce(auth.jwt()->'app_metadata'->>'role','')='admin');

-- Admin-only reporting of moderation/review actions.
create table if not exists public.naija_admin_audit_log (
 id uuid primary key default gen_random_uuid(),
 admin_id uuid not null references auth.users(id),
 action text not null check(action in ('dispute_upheld','dispute_voided')),
 target_id uuid not null,
 details jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now()
);
alter table public.naija_admin_audit_log enable row level security;
revoke all on public.naija_admin_audit_log from anon, authenticated;
grant select on public.naija_admin_audit_log to authenticated;
create policy naija_admin_audit_admin_read on public.naija_admin_audit_log
 for select to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role','')='admin');

create or replace function public.admin_review_naija_league_dispute(p_fixture_id uuid,p_outcome text)
returns void language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_fixture public.naija_league_fixtures%rowtype;
begin
 if v_user is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 if p_outcome not in ('upheld','voided') then raise exception 'Choose upheld or voided'; end if;
 select * into v_fixture from public.naija_league_fixtures where id=p_fixture_id for update;
 if not found or v_fixture.status<>'disputed' then raise exception 'Disputed fixture not found'; end if;
 if p_outcome='upheld' then
  update public.naija_league_fixtures set status='completed',confirmed_at=now(),reviewed_by=v_user,reviewed_at=now(),review_outcome='upheld' where id=p_fixture_id;
 else
  update public.naija_league_fixtures set status='scheduled',proposed_winner_id=null,submitted_by=null,confirmed_at=null,disputed_by=null,dispute_reason=null,evidence_url=null,result_note=null,reviewed_by=v_user,reviewed_at=now(),review_outcome='voided' where id=p_fixture_id;
 end if;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details)
 values(v_user,case when p_outcome='upheld' then 'dispute_upheld' else 'dispute_voided' end,p_fixture_id,
 jsonb_build_object('previous_status',v_fixture.status,'winner_team_id',v_fixture.proposed_winner_id,'dispute_reason',v_fixture.dispute_reason));
end; $$;
revoke all on function public.admin_review_naija_league_dispute(uuid,text) from public,anon;
grant execute on function public.admin_review_naija_league_dispute(uuid,text) to authenticated;
