-- Build 076: tournament prize awards and controlled payout requests.
create table if not exists public.naija_prize_awards (
 id uuid primary key default gen_random_uuid(), tournament_id uuid not null references public.naija_tournaments(id) on delete restrict,
 player_id uuid not null references auth.users(id) on delete restrict, place integer not null check(place between 1 and 64),
 amount_kobo bigint not null check(amount_kobo>0), status text not null default 'available' check(status in ('available','requested','paid','cancelled')),
 awarded_by uuid not null references auth.users(id), awarded_at timestamptz not null default now(), unique(tournament_id,player_id), unique(tournament_id,place)
);
create table if not exists public.naija_prize_payout_requests (
 id uuid primary key default gen_random_uuid(), award_id uuid not null unique references public.naija_prize_awards(id) on delete restrict,
 player_id uuid not null references auth.users(id) on delete restrict, payout_method text not null check(payout_method in ('bank_transfer','manual_contact')),
 account_name text not null check(char_length(trim(account_name)) between 2 and 100), bank_name text, account_number_last4 text,
 status text not null default 'pending' check(status in ('pending','approved','rejected','paid')),
 admin_note text, provider_reference text, reviewed_by uuid references auth.users(id), requested_at timestamptz not null default now(), reviewed_at timestamptz, paid_at timestamptz
);
alter table public.naija_prize_awards enable row level security;
alter table public.naija_prize_payout_requests enable row level security;
revoke all on public.naija_prize_awards,public.naija_prize_payout_requests from anon,authenticated;
grant select on public.naija_prize_awards,public.naija_prize_payout_requests to authenticated;
create policy naija_prize_awards_read_self on public.naija_prize_awards for select to authenticated using(player_id=auth.uid());
create policy naija_prize_payout_read_self on public.naija_prize_payout_requests for select to authenticated using(player_id=auth.uid());

create or replace function public.get_my_naija_prizes() returns jsonb language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_awards jsonb;
begin
 if v_uid is null then raise exception 'Sign in required'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',a.id,'tournament_id',a.tournament_id,'tournament',t.title,'place',a.place,'amount_kobo',a.amount_kobo,'status',a.status,'awarded_at',a.awarded_at,'payout',case when r.id is null then null else jsonb_build_object('id',r.id,'status',r.status,'method',r.payout_method,'requested_at',r.requested_at,'admin_note',r.admin_note) end) order by a.awarded_at desc),'[]'::jsonb)
 into v_awards from public.naija_prize_awards a join public.naija_tournaments t on t.id=a.tournament_id left join public.naija_prize_payout_requests r on r.award_id=a.id where a.player_id=v_uid;
 return jsonb_build_object('awards',v_awards);
end $$;

create or replace function public.request_naija_prize_payout(p_award_id uuid,p_method text,p_account_name text,p_bank_name text default null,p_last4 text default null)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_uid uuid:=auth.uid(); v_award public.naija_prize_awards%rowtype; v_id uuid;
begin
 if v_uid is null then raise exception 'Sign in required'; end if;
 if p_method not in ('bank_transfer','manual_contact') then raise exception 'Invalid payout method'; end if;
 if char_length(trim(coalesce(p_account_name,''))) not between 2 and 100 then raise exception 'Enter the account holder name'; end if;
 if p_method='bank_transfer' and (char_length(trim(coalesce(p_bank_name,'')))<2 or coalesce(p_last4,'') !~ '^[0-9]{4}$') then raise exception 'Enter bank name and the final four account digits'; end if;
 select * into v_award from public.naija_prize_awards where id=p_award_id and player_id=v_uid for update;
 if not found or v_award.status<>'available' then raise exception 'Prize is unavailable for payout request'; end if;
 insert into public.naija_prize_payout_requests(award_id,player_id,payout_method,account_name,bank_name,account_number_last4)
 values(p_award_id,v_uid,p_method,trim(p_account_name),nullif(trim(p_bank_name),''),nullif(p_last4,'')) returning id into v_id;
 update public.naija_prize_awards set status='requested' where id=p_award_id;
 return v_id;
end $$;

create or replace function public.admin_award_naija_tournament_prize(p_tournament_id uuid,p_player_id uuid,p_place integer,p_amount_kobo bigint)
returns uuid language plpgsql security definer set search_path='' as $$
declare v_admin uuid:=auth.uid(); v_id uuid;
begin
 if v_admin is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 if p_place not between 1 and 64 or p_amount_kobo not between 1 and 1000000000 then raise exception 'Invalid prize place or amount'; end if;
 if not exists(select 1 from public.naija_tournaments where id=p_tournament_id and status='completed') then raise exception 'Tournament must be completed before awarding prizes'; end if;
 if not exists(select 1 from public.naija_tournament_players where tournament_id=p_tournament_id and player_id=p_player_id) then raise exception 'Prize recipient was not a tournament participant'; end if;
 insert into public.naija_prize_awards(tournament_id,player_id,place,amount_kobo,awarded_by) values(p_tournament_id,p_player_id,p_place,p_amount_kobo,v_admin) returning id into v_id;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details) values(v_admin,'tournament_prize_awarded',v_id,jsonb_build_object('tournament_id',p_tournament_id,'player_id',p_player_id,'place',p_place,'amount_kobo',p_amount_kobo));
 return v_id;
end $$;

create or replace function public.get_naija_prize_admin_queue() returns jsonb language plpgsql security definer set search_path='' as $$
declare v_data jsonb;
begin
 if auth.uid() is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',r.id,'award_id',a.id,'player_id',r.player_id,'player',p.display_name,'tournament',t.title,'place',a.place,'amount_kobo',a.amount_kobo,'method',r.payout_method,'account_name',r.account_name,'bank_name',r.bank_name,'last4',r.account_number_last4,'status',r.status,'requested_at',r.requested_at,'admin_note',r.admin_note) order by r.requested_at),'[]'::jsonb)
 into v_data from public.naija_prize_payout_requests r join public.naija_prize_awards a on a.id=r.award_id join public.naija_tournaments t on t.id=a.tournament_id left join public.profiles p on p.id=r.player_id where r.status in ('pending','approved');
 return jsonb_build_object('requests',v_data);
end $$;

create or replace function public.admin_resolve_naija_prize_payout(p_request_id uuid,p_outcome text,p_note text default null,p_provider_reference text default null)
returns void language plpgsql security definer set search_path='' as $$
declare v_admin uuid:=auth.uid(); v_req public.naija_prize_payout_requests%rowtype;
begin
 if v_admin is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 if p_outcome not in ('approved','rejected','paid') then raise exception 'Invalid payout outcome'; end if;
 select * into v_req from public.naija_prize_payout_requests where id=p_request_id for update;
 if not found then raise exception 'Payout request not found'; end if;
 if p_outcome='paid' and (v_req.status<>'approved' or char_length(trim(coalesce(p_provider_reference,'')))<4) then raise exception 'Approve request first and enter verified payout reference'; end if;
 if p_outcome in ('approved','rejected') and v_req.status<>'pending' then raise exception 'Only pending requests can be reviewed'; end if;
 update public.naija_prize_payout_requests set status=p_outcome,admin_note=nullif(left(trim(coalesce(p_note,'')),500),''),provider_reference=case when p_outcome='paid' then trim(p_provider_reference) else provider_reference end,reviewed_by=v_admin,reviewed_at=now(),paid_at=case when p_outcome='paid' then now() else paid_at end where id=p_request_id;
 if p_outcome in ('rejected','paid') then update public.naija_prize_awards set status=case when p_outcome='paid' then 'paid' else 'available' end where id=v_req.award_id; end if;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details) values(v_admin,case when p_outcome='paid' then 'prize_payout_paid' when p_outcome='approved' then 'prize_payout_approved' else 'prize_payout_rejected' end,p_request_id,jsonb_build_object('player_id',v_req.player_id,'award_id',v_req.award_id,'outcome',p_outcome,'provider_reference',p_provider_reference));
end $$;

alter table public.naija_admin_audit_log drop constraint if exists naija_admin_audit_log_action_check;
alter table public.naija_admin_audit_log add constraint naija_admin_audit_log_action_check check(action in ('dispute_upheld','dispute_voided','player_report_reviewed','player_report_dismissed','player_enforcement_issued','player_appeal_accepted','player_appeal_rejected','payment_verified','payment_failed','tournament_prize_awarded','prize_payout_approved','prize_payout_rejected','prize_payout_paid'));
revoke all on function public.get_my_naija_prizes() from public,anon;
revoke all on function public.request_naija_prize_payout(uuid,text,text,text,text) from public,anon;
revoke all on function public.admin_award_naija_tournament_prize(uuid,uuid,integer,bigint) from public,anon;
revoke all on function public.get_naija_prize_admin_queue() from public,anon;
revoke all on function public.admin_resolve_naija_prize_payout(uuid,text,text,text) from public,anon;
grant execute on function public.get_my_naija_prizes() to authenticated;
grant execute on function public.request_naija_prize_payout(uuid,text,text,text,text) to authenticated;
grant execute on function public.admin_award_naija_tournament_prize(uuid,uuid,integer,bigint) to authenticated;
grant execute on function public.get_naija_prize_admin_queue() to authenticated;
grant execute on function public.admin_resolve_naija_prize_payout(uuid,text,text,text) to authenticated;
