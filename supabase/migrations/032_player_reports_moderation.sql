-- Build 072: player reporting and administrator moderation queue.
create table if not exists public.naija_player_reports (
 id uuid primary key default gen_random_uuid(),
 reporter_id uuid not null references auth.users(id) on delete cascade,
 reported_player_id uuid not null references auth.users(id) on delete cascade,
 category text not null check(category in ('harassment','cheating','impersonation','scam_or_spam','other')),
 description text not null check(char_length(trim(description)) between 20 and 2000),
 status text not null default 'open' check(status in ('open','reviewed','dismissed')),
 admin_note text,
 reviewed_by uuid references auth.users(id),
 reviewed_at timestamptz,
 created_at timestamptz not null default now(),
 check(reporter_id <> reported_player_id)
);
create index if not exists naija_player_reports_status_created_idx on public.naija_player_reports(status,created_at desc);
alter table public.naija_player_reports enable row level security;
revoke all on public.naija_player_reports from anon, authenticated;
grant select on public.naija_player_reports to authenticated;
create policy naija_player_reports_participant_or_admin_read on public.naija_player_reports
 for select to authenticated using (
  reporter_id=auth.uid() or coalesce(auth.jwt()->'app_metadata'->>'role','')='admin'
 );

create or replace function public.submit_naija_player_report(p_reported_player_id uuid,p_category text,p_description text)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_reporter uuid:=auth.uid(); v_id uuid;
begin
 if v_reporter is null then raise exception 'Sign in required'; end if;
 if p_reported_player_id is null or p_reported_player_id=v_reporter then raise exception 'Choose another player to report'; end if;
 if p_category not in ('harassment','cheating','impersonation','scam_or_spam','other') then raise exception 'Invalid report category'; end if;
 if char_length(trim(coalesce(p_description,''))) not between 20 and 2000 then raise exception 'Description must be 20–2000 characters'; end if;
 if not exists(select 1 from public.profiles where id=p_reported_player_id) then raise exception 'Player account not found'; end if;
 if (select count(*) from public.naija_player_reports where reporter_id=v_reporter and created_at>now()-interval '24 hours')>=5 then raise exception 'Daily report limit reached'; end if;
 insert into public.naija_player_reports(reporter_id,reported_player_id,category,description)
 values(v_reporter,p_reported_player_id,p_category,trim(p_description)) returning id into v_id;
 return v_id;
end; $$;

alter table public.naija_admin_audit_log drop constraint if exists naija_admin_audit_log_action_check;
alter table public.naija_admin_audit_log add constraint naija_admin_audit_log_action_check check(action in ('dispute_upheld','dispute_voided','player_report_reviewed','player_report_dismissed'));

create or replace function public.admin_resolve_naija_player_report(p_report_id uuid,p_outcome text,p_admin_note text default null)
returns void language plpgsql security definer set search_path='' as $$
declare v_admin uuid:=auth.uid(); v_report public.naija_player_reports%rowtype;
begin
 if v_admin is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 if p_outcome not in ('reviewed','dismissed') then raise exception 'Choose reviewed or dismissed'; end if;
 if char_length(coalesce(p_admin_note,''))>1000 then raise exception 'Admin note is too long'; end if;
 select * into v_report from public.naija_player_reports where id=p_report_id for update;
 if not found or v_report.status<>'open' then raise exception 'Open report not found'; end if;
 update public.naija_player_reports set status=p_outcome,admin_note=nullif(trim(p_admin_note),''),reviewed_by=v_admin,reviewed_at=now() where id=p_report_id;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details)
 values(v_admin,case when p_outcome='reviewed' then 'player_report_reviewed' else 'player_report_dismissed' end,p_report_id,jsonb_build_object('reported_player_id',v_report.reported_player_id,'category',v_report.category,'note',p_admin_note));
end; $$;
revoke all on function public.submit_naija_player_report(uuid,text,text) from public,anon;
revoke all on function public.admin_resolve_naija_player_report(uuid,text,text) from public,anon;
grant execute on function public.submit_naija_player_report(uuid,text,text) to authenticated;
grant execute on function public.admin_resolve_naija_player_report(uuid,text,text) to authenticated;

create or replace function public.get_naija_admin_overview()
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_result jsonb;
begin
 if auth.uid() is null or coalesce(auth.jwt()->'app_metadata'->>'role','') <> 'admin' then raise exception 'Platform administrator access required'; end if;
 select jsonb_build_object(
  'teams',(select count(*) from public.naija_league_teams),
  'members',(select count(*) from public.naija_league_members),
  'fixtures',(select count(*) from public.naija_league_fixtures),
  'disputed',(select count(*) from public.naija_league_fixtures where status='disputed'),
  'pending',(select count(*) from public.naija_league_fixtures where status='awaiting_confirmation'),
  'completed',(select count(*) from public.naija_league_fixtures where status='completed'),
  'disputes',coalesce((select jsonb_agg(jsonb_build_object('id',f.id,'round_number',f.round_number,'scheduled_at',f.scheduled_at,'home_team',h.team_name,'home_state',h.state_name,'away_team',a.team_name,'away_state',a.state_name,'reason',f.dispute_reason,'evidence_url',f.evidence_url,'result_note',f.result_note,'proposed_winner',w.team_name,'created_at',f.created_at) order by f.created_at asc) from public.naija_league_fixtures f join public.naija_league_teams h on h.id=f.home_team_id join public.naija_league_teams a on a.id=f.away_team_id left join public.naija_league_teams w on w.id=f.proposed_winner_id where f.status='disputed'),'[]'::jsonb),
  'open_reports',(select count(*) from public.naija_player_reports where status='open'),
  'reports',coalesce((select jsonb_agg(jsonb_build_object('id',r.id,'reporter',rp.display_name,'reported_player_id',r.reported_player_id,'reported_player',tp.display_name,'category',r.category,'description',r.description,'created_at',r.created_at) order by r.created_at asc) from public.naija_player_reports r join public.profiles rp on rp.id=r.reporter_id join public.profiles tp on tp.id=r.reported_player_id where r.status='open'),'[]'::jsonb)
 ) into v_result;
 return v_result;
end; $$;
revoke all on function public.get_naija_admin_overview() from public,anon;
grant execute on function public.get_naija_admin_overview() to authenticated;
