-- Build 073: player enforcement records and appeal workflow.
create table if not exists public.naija_player_enforcements (
 id uuid primary key default gen_random_uuid(),
 player_id uuid not null references auth.users(id) on delete cascade,
 admin_id uuid not null references auth.users(id),
 action text not null check(action in ('temporary_suspension','permanent_ban','lifted')),
 reason text not null check(char_length(trim(reason)) between 10 and 1500),
 starts_at timestamptz not null default now(), expires_at timestamptz,
 status text not null default 'active' check(status in ('active','lifted','expired')),
 lifted_by uuid references auth.users(id), lifted_at timestamptz,
 created_at timestamptz not null default now(),
 check((action='temporary_suspension' and expires_at is not null) or action<>'temporary_suspension'),
 check(expires_at is null or expires_at>starts_at)
);
create index if not exists naija_player_enforcements_player_idx on public.naija_player_enforcements(player_id,status,created_at desc);
alter table public.naija_player_enforcements enable row level security;
revoke all on public.naija_player_enforcements from anon,authenticated;
grant select on public.naija_player_enforcements to authenticated;
create policy naija_player_enforcement_read_self_or_admin on public.naija_player_enforcements for select to authenticated using(player_id=auth.uid() or coalesce(auth.jwt()->'app_metadata'->>'role','')='admin');

create table if not exists public.naija_player_appeals (
 id uuid primary key default gen_random_uuid(),
 enforcement_id uuid not null references public.naija_player_enforcements(id) on delete cascade,
 player_id uuid not null references auth.users(id) on delete cascade,
 message text not null check(char_length(trim(message)) between 30 and 2000),
 status text not null default 'pending' check(status in ('pending','accepted','rejected')),
 admin_note text, reviewed_by uuid references auth.users(id), reviewed_at timestamptz,
 created_at timestamptz not null default now()
);
create index if not exists naija_player_appeals_status_idx on public.naija_player_appeals(status,created_at);
alter table public.naija_player_appeals enable row level security;
revoke all on public.naija_player_appeals from anon,authenticated;
grant select on public.naija_player_appeals to authenticated;
create policy naija_player_appeals_read_self_or_admin on public.naija_player_appeals for select to authenticated using(player_id=auth.uid() or coalesce(auth.jwt()->'app_metadata'->>'role','')='admin');

create or replace function public.get_my_naija_enforcement_status()
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_id uuid:=auth.uid(); v_result jsonb;
begin
 if v_id is null then raise exception 'Sign in required'; end if;
 select jsonb_build_object('id',e.id,'action',e.action,'reason',e.reason,'starts_at',e.starts_at,'expires_at',e.expires_at,'status',e.status,'appeal',a.status,'appeal_id',a.id)
 into v_result from public.naija_player_enforcements e left join lateral (select id,status from public.naija_player_appeals where enforcement_id=e.id order by created_at desc limit 1) a on true
 where e.player_id=v_id and e.status='active' and (e.expires_at is null or e.expires_at>now()) order by e.created_at desc limit 1;
 return coalesce(v_result,'{}'::jsonb);
end; $$;

create or replace function public.submit_naija_player_appeal(p_enforcement_id uuid,p_message text)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_player uuid:=auth.uid(); v_id uuid;
begin
 if v_player is null then raise exception 'Sign in required'; end if;
 if char_length(trim(coalesce(p_message,''))) not between 30 and 2000 then raise exception 'Appeal must be 30–2000 characters'; end if;
 if not exists(select 1 from public.naija_player_enforcements where id=p_enforcement_id and player_id=v_player and status='active' and (expires_at is null or expires_at>now())) then raise exception 'Active enforcement not found'; end if;
 if exists(select 1 from public.naija_player_appeals where enforcement_id=p_enforcement_id and status='pending') then raise exception 'An appeal is already pending'; end if;
 insert into public.naija_player_appeals(enforcement_id,player_id,message) values(p_enforcement_id,v_player,trim(p_message)) returning id into v_id;
 return v_id;
end; $$;

create or replace function public.admin_issue_naija_enforcement(p_player_id uuid,p_action text,p_reason text,p_duration_hours integer default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_admin uuid:=auth.uid(); v_id uuid; v_expiry timestamptz;
begin
 if v_admin is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 if p_action not in ('temporary_suspension','permanent_ban') then raise exception 'Invalid enforcement action'; end if;
 if not exists(select 1 from public.profiles where id=p_player_id) then raise exception 'Player not found'; end if;
 if char_length(trim(coalesce(p_reason,''))) not between 10 and 1500 then raise exception 'Reason must be 10–1500 characters'; end if;
 if p_action='temporary_suspension' and (p_duration_hours is null or p_duration_hours<1 or p_duration_hours>8760) then raise exception 'Suspension duration must be 1–8760 hours'; end if;
 if p_action='permanent_ban' and p_duration_hours is not null then raise exception 'Permanent bans cannot have a duration'; end if;
 if p_action='temporary_suspension' then v_expiry:=now()+make_interval(hours=>p_duration_hours); end if;
 update public.naija_player_enforcements set status='lifted',action='lifted',lifted_by=v_admin,lifted_at=now() where player_id=p_player_id and status='active' and (expires_at is null or expires_at>now());
 insert into public.naija_player_enforcements(player_id,admin_id,action,reason,expires_at) values(p_player_id,v_admin,p_action,trim(p_reason),v_expiry) returning id into v_id;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details) values(v_admin,'player_enforcement_issued',v_id,jsonb_build_object('player_id',p_player_id,'action',p_action,'expires_at',v_expiry));
 return v_id;
end; $$;

create or replace function public.admin_review_naija_player_appeal(p_appeal_id uuid,p_outcome text,p_admin_note text default null)
returns void language plpgsql security definer set search_path='' as $$
declare v_admin uuid:=auth.uid(); v_appeal public.naija_player_appeals%rowtype;
begin
 if v_admin is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 if p_outcome not in ('accepted','rejected') then raise exception 'Invalid appeal decision'; end if;
 if char_length(coalesce(p_admin_note,''))>1000 then raise exception 'Admin note too long'; end if;
 select * into v_appeal from public.naija_player_appeals where id=p_appeal_id for update;
 if not found or v_appeal.status<>'pending' then raise exception 'Pending appeal not found'; end if;
 update public.naija_player_appeals set status=p_outcome,admin_note=nullif(trim(p_admin_note),''),reviewed_by=v_admin,reviewed_at=now() where id=p_appeal_id;
 if p_outcome='accepted' then update public.naija_player_enforcements set status='lifted',action='lifted',lifted_by=v_admin,lifted_at=now() where id=v_appeal.enforcement_id and status='active'; end if;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details) values(v_admin,case when p_outcome='accepted' then 'player_appeal_accepted' else 'player_appeal_rejected' end,p_appeal_id,jsonb_build_object('player_id',v_appeal.player_id,'note',p_admin_note));
end; $$;

create or replace function public.get_naija_enforcement_admin_queue()
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_result jsonb;
begin
 if auth.uid() is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 select jsonb_build_object(
 'enforcements',coalesce((select jsonb_agg(jsonb_build_object('id',e.id,'player_id',e.player_id,'player',p.display_name,'action',e.action,'reason',e.reason,'expires_at',e.expires_at,'created_at',e.created_at) order by e.created_at desc) from public.naija_player_enforcements e join public.profiles p on p.id=e.player_id where e.status='active' and (e.expires_at is null or e.expires_at>now())),'[]'::jsonb),
 'appeals',coalesce((select jsonb_agg(jsonb_build_object('id',a.id,'player',p.display_name,'message',a.message,'action',e.action,'reason',e.reason,'created_at',a.created_at) order by a.created_at) from public.naija_player_appeals a join public.profiles p on p.id=a.player_id join public.naija_player_enforcements e on e.id=a.enforcement_id where a.status='pending'),'[]'::jsonb)
 ) into v_result;
 return v_result;
end; $$;

alter table public.naija_admin_audit_log drop constraint if exists naija_admin_audit_log_action_check;
alter table public.naija_admin_audit_log add constraint naija_admin_audit_log_action_check check(action in ('dispute_upheld','dispute_voided','player_report_reviewed','player_report_dismissed','player_enforcement_issued','player_appeal_accepted','player_appeal_rejected'));
revoke all on function public.get_my_naija_enforcement_status() from public,anon;
revoke all on function public.submit_naija_player_appeal(uuid,text) from public,anon;
revoke all on function public.admin_issue_naija_enforcement(uuid,text,text,integer) from public,anon;
revoke all on function public.admin_review_naija_player_appeal(uuid,text,text) from public,anon;
revoke all on function public.get_naija_enforcement_admin_queue() from public,anon;
grant execute on function public.get_my_naija_enforcement_status() to authenticated;
grant execute on function public.submit_naija_player_appeal(uuid,text) to authenticated;
grant execute on function public.admin_issue_naija_enforcement(uuid,text,text,integer) to authenticated;
grant execute on function public.admin_review_naija_player_appeal(uuid,text,text) to authenticated;
grant execute on function public.get_naija_enforcement_admin_queue() to authenticated;
