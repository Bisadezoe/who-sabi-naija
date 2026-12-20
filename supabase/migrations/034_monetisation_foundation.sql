-- Build 074: auditable monetisation foundation. Amounts are stored in NGN kobo.
create table if not exists public.naija_membership_plans (
 id text primary key, name text not null, price_kobo bigint not null check(price_kobo>=0), duration_days integer not null check(duration_days between 1 and 366), benefits jsonb not null default '[]'::jsonb, active boolean not null default true, created_at timestamptz not null default now()
);
insert into public.naija_membership_plans(id,name,price_kobo,duration_days,benefits) values
 ('rookie_plus','Rookie Plus',150000,30,'["Premium profile badge","Member-only missions"]'::jsonb),
 ('champion','Champion',350000,30,'["Champion profile badge","Premium missions","Priority tournament registration"]'::jsonb)
on conflict(id) do nothing;

create table if not exists public.naija_payment_orders (
 id uuid primary key default gen_random_uuid(), player_id uuid not null references auth.users(id) on delete cascade,
 order_type text not null check(order_type in ('wallet_topup','premium_membership','tournament_entry')),
 amount_kobo bigint not null check(amount_kobo between 10000 and 100000000), currency text not null default 'NGN' check(currency='NGN'),
 reference text not null unique, status text not null default 'pending' check(status in ('pending','paid','failed','cancelled')),
 plan_id text references public.naija_membership_plans(id), tournament_id uuid, provider text, provider_reference text,
 verified_by uuid references auth.users(id), verified_at timestamptz, metadata jsonb not null default '{}'::jsonb, created_at timestamptz not null default now(),
 check((order_type='premium_membership' and plan_id is not null) or order_type<>'premium_membership')
);
create index if not exists naija_payment_orders_player_idx on public.naija_payment_orders(player_id,created_at desc);
create index if not exists naija_payment_orders_status_idx on public.naija_payment_orders(status,created_at);

create table if not exists public.naija_wallet_ledger (
 id uuid primary key default gen_random_uuid(), player_id uuid not null references auth.users(id) on delete cascade,
 entry_type text not null check(entry_type in ('topup','tournament_entry','prize','refund','adjustment')),
 amount_kobo bigint not null check(amount_kobo<>0), reference text not null unique, description text not null,
 payment_order_id uuid references public.naija_payment_orders(id), created_at timestamptz not null default now()
);
create index if not exists naija_wallet_ledger_player_idx on public.naija_wallet_ledger(player_id,created_at desc);

create table if not exists public.naija_player_memberships (
 player_id uuid primary key references auth.users(id) on delete cascade, plan_id text not null references public.naija_membership_plans(id),
 starts_at timestamptz not null default now(), expires_at timestamptz not null, payment_order_id uuid not null unique references public.naija_payment_orders(id), updated_at timestamptz not null default now()
);

create table if not exists public.naija_tournament_fee_records (
 id uuid primary key default gen_random_uuid(), tournament_id uuid not null, player_id uuid not null references auth.users(id) on delete cascade,
 payment_order_id uuid not null unique references public.naija_payment_orders(id), status text not null default 'pending' check(status in ('pending','paid','refunded')),
 created_at timestamptz not null default now()
);

alter table public.naija_membership_plans enable row level security;
alter table public.naija_payment_orders enable row level security;
alter table public.naija_wallet_ledger enable row level security;
alter table public.naija_player_memberships enable row level security;
alter table public.naija_tournament_fee_records enable row level security;
revoke all on public.naija_membership_plans,public.naija_payment_orders,public.naija_wallet_ledger,public.naija_player_memberships,public.naija_tournament_fee_records from anon,authenticated;
grant select on public.naija_membership_plans,public.naija_payment_orders,public.naija_wallet_ledger,public.naija_player_memberships to authenticated;
create policy naija_active_plans_read on public.naija_membership_plans for select to authenticated using(active);
create policy naija_orders_read_self on public.naija_payment_orders for select to authenticated using(player_id=auth.uid());
create policy naija_wallet_read_self on public.naija_wallet_ledger for select to authenticated using(player_id=auth.uid());
create policy naija_membership_read_self on public.naija_player_memberships for select to authenticated using(player_id=auth.uid());

create or replace function public.create_naija_payment_order(p_order_type text,p_amount_kobo bigint,p_plan_id text default null,p_tournament_id uuid default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_player uuid:=auth.uid(); v_ref text; v_id uuid; v_amount bigint:=p_amount_kobo; v_days integer;
begin
 if v_player is null then raise exception 'Sign in required'; end if;
 if p_order_type not in ('wallet_topup','premium_membership','tournament_entry') then raise exception 'Unsupported order type'; end if;
 if p_order_type='premium_membership' then
   select price_kobo,duration_days into v_amount,v_days from public.naija_membership_plans where id=p_plan_id and active;
   if v_amount is null then raise exception 'Membership plan unavailable'; end if;
 elsif p_order_type='tournament_entry' then raise exception 'Tournament entry payments are not enabled until tournament pricing is configured';
 elsif v_amount not between 10000 and 100000000 then raise exception 'Top-up must be between NGN 100 and NGN 1,000,000';
 end if;
 v_ref:='NP-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,20));
 insert into public.naija_payment_orders(player_id,order_type,amount_kobo,reference,plan_id,tournament_id)
 values(v_player,p_order_type,v_amount,v_ref,p_plan_id,p_tournament_id) returning id into v_id;
 return jsonb_build_object('id',v_id,'reference',v_ref,'amount_kobo',v_amount,'currency','NGN','status','pending');
end; $$;

create or replace function public.get_my_naija_wallet()
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_player uuid:=auth.uid(); v_balance bigint; v_entries jsonb; v_orders jsonb; v_membership jsonb;
begin
 if v_player is null then raise exception 'Sign in required'; end if;
 select coalesce(sum(amount_kobo),0) into v_balance from public.naija_wallet_ledger where player_id=v_player;
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'entry_type',entry_type,'amount_kobo',amount_kobo,'description',description,'created_at',created_at) order by created_at desc),'[]'::jsonb) into v_entries from (select * from public.naija_wallet_ledger where player_id=v_player order by created_at desc limit 30) x;
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'order_type',order_type,'amount_kobo',amount_kobo,'reference',reference,'status',status,'created_at',created_at) order by created_at desc),'[]'::jsonb) into v_orders from (select * from public.naija_payment_orders where player_id=v_player order by created_at desc limit 20) y;
 select jsonb_build_object('plan',p.name,'expires_at',m.expires_at) into v_membership from public.naija_player_memberships m join public.naija_membership_plans p on p.id=m.plan_id where m.player_id=v_player and m.expires_at>now();
 return jsonb_build_object('balance_kobo',v_balance,'entries',v_entries,'orders',v_orders,'membership',coalesce(v_membership,'null'::jsonb));
end; $$;

create or replace function public.admin_reconcile_naija_payment(p_order_id uuid,p_outcome text,p_provider_reference text)
returns void language plpgsql security definer set search_path='' as $$
declare v_admin uuid:=auth.uid(); v_order public.naija_payment_orders%rowtype; v_days integer;
begin
 if v_admin is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 if p_outcome not in ('paid','failed') then raise exception 'Invalid reconciliation outcome'; end if;
 if p_outcome='paid' and char_length(trim(coalesce(p_provider_reference,'')))<4 then raise exception 'Enter the external transaction reference'; end if;
 select * into v_order from public.naija_payment_orders where id=p_order_id for update;
 if not found or v_order.status<>'pending' then raise exception 'Pending payment order not found'; end if;
 update public.naija_payment_orders set status=p_outcome,provider='manual_admin_verification',provider_reference=nullif(trim(p_provider_reference),''),verified_by=v_admin,verified_at=now() where id=p_order_id;
 if p_outcome='paid' and v_order.order_type='wallet_topup' then
   insert into public.naija_wallet_ledger(player_id,entry_type,amount_kobo,reference,description,payment_order_id)
   values(v_order.player_id,'topup',v_order.amount_kobo,'PAY-'||v_order.id::text,'Wallet top-up · '||v_order.reference,v_order.id);
 elsif p_outcome='paid' and v_order.order_type='premium_membership' then
   select duration_days into v_days from public.naija_membership_plans where id=v_order.plan_id and active;
   if v_days is null then raise exception 'Membership plan is no longer active'; end if;
   insert into public.naija_player_memberships(player_id,plan_id,starts_at,expires_at,payment_order_id)
   values(v_order.player_id,v_order.plan_id,now(),now()+make_interval(days=>v_days),v_order.id)
   on conflict(player_id) do update set plan_id=excluded.plan_id,starts_at=now(),expires_at=greatest(public.naija_player_memberships.expires_at,now())+make_interval(days=>v_days),payment_order_id=excluded.payment_order_id,updated_at=now();
 end if;
 insert into public.naija_admin_audit_log(admin_id,action,target_id,details) values(v_admin,case when p_outcome='paid' then 'payment_verified' else 'payment_failed' end,p_order_id,jsonb_build_object('player_id',v_order.player_id,'amount_kobo',v_order.amount_kobo,'order_type',v_order.order_type,'reference',v_order.reference));
end; $$;

create or replace function public.get_naija_payment_admin_queue()
returns jsonb language plpgsql security definer set search_path='' as $$ declare v_data jsonb;
begin
 if auth.uid() is null or coalesce(auth.jwt()->'app_metadata'->>'role','')<>'admin' then raise exception 'Platform administrator access required'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',o.id,'player',p.display_name,'player_id',o.player_id,'order_type',o.order_type,'amount_kobo',o.amount_kobo,'reference',o.reference,'created_at',o.created_at) order by o.created_at),'[]'::jsonb) into v_data from public.naija_payment_orders o left join public.profiles p on p.id=o.player_id where o.status='pending';
 return jsonb_build_object('pending',v_data);
end; $$;

alter table public.naija_admin_audit_log drop constraint if exists naija_admin_audit_log_action_check;
alter table public.naija_admin_audit_log add constraint naija_admin_audit_log_action_check check(action in ('dispute_upheld','dispute_voided','player_report_reviewed','player_report_dismissed','player_enforcement_issued','player_appeal_accepted','player_appeal_rejected','payment_verified','payment_failed'));
revoke all on function public.create_naija_payment_order(text,bigint,text,uuid) from public,anon;
revoke all on function public.get_my_naija_wallet() from public,anon;
revoke all on function public.admin_reconcile_naija_payment(uuid,text,text) from public,anon;
revoke all on function public.get_naija_payment_admin_queue() from public,anon;
grant execute on function public.create_naija_payment_order(text,bigint,text,uuid) to authenticated;
grant execute on function public.get_my_naija_wallet() to authenticated;
grant execute on function public.admin_reconcile_naija_payment(uuid,text,text) to authenticated;
grant execute on function public.get_naija_payment_admin_queue() to authenticated;
