-- Build 064: escrow-backed player-to-player item trading. Run after migrations 001-023.
create table if not exists public.naija_quest_trades (
 id uuid primary key default gen_random_uuid(),
 sender_id uuid not null references auth.users(id) on delete cascade,
 recipient_id uuid not null references auth.users(id) on delete cascade,
 offered_item_key text not null references public.naija_quest_equipment(item_key),
 offered_quantity integer not null check(offered_quantity between 1 and 999),
 requested_item_key text not null references public.naija_quest_equipment(item_key),
 requested_quantity integer not null check(requested_quantity between 1 and 999),
 status text not null default 'pending' check(status in ('pending','accepted','declined','cancelled')),
 created_at timestamptz not null default now(),
 resolved_at timestamptz,
 constraint quest_trade_not_self check(sender_id<>recipient_id)
);
create index if not exists naija_quest_trades_recipient_status_idx on public.naija_quest_trades(recipient_id,status,created_at desc);
create index if not exists naija_quest_trades_sender_status_idx on public.naija_quest_trades(sender_id,status,created_at desc);
alter table public.naija_quest_trades enable row level security;
drop policy if exists quest_trade_participant_read on public.naija_quest_trades;
create policy quest_trade_participant_read on public.naija_quest_trades for select to authenticated using(sender_id=auth.uid() or recipient_id=auth.uid());
revoke all on public.naija_quest_trades from anon,authenticated;
grant select on public.naija_quest_trades to authenticated;

create or replace function public.create_naija_quest_trade(
 p_recipient_id uuid,p_offered_item_key text,p_offered_quantity integer,
 p_requested_item_key text,p_requested_quantity integer
) returns uuid language plpgsql security definer set search_path='' as $$
declare v_sender uuid:=auth.uid(); v_trade uuid; v_qty integer; v_slot_count integer;
begin
 if v_sender is null then raise exception 'Sign in required'; end if;
 if p_recipient_id is null or p_recipient_id=v_sender then raise exception 'Choose another player'; end if;
 if p_offered_quantity not between 1 and 999 or p_requested_quantity not between 1 and 999 then raise exception 'Trade quantities must be between 1 and 999'; end if;
 if not exists(select 1 from auth.users where id=p_recipient_id) then raise exception 'Recipient account not found'; end if;
 if not exists(select 1 from public.naija_quest_equipment where item_key=p_offered_item_key) or not exists(select 1 from public.naija_quest_equipment where item_key=p_requested_item_key) then raise exception 'Unknown item'; end if;
 select quantity into v_qty from public.player_quest_inventory where user_id=v_sender and item_key=p_offered_item_key for update;
 if coalesce(v_qty,0)<p_offered_quantity then raise exception 'You do not have enough of that item'; end if;
 select count(*) into v_slot_count from public.player_quest_equipment_slots where user_id=v_sender and item_key=p_offered_item_key;
 if v_slot_count>0 and (select slot from public.naija_quest_equipment where item_key=p_offered_item_key)<>'consumable' then raise exception 'Unequip this item before offering it'; end if;
 update public.player_quest_inventory set quantity=quantity-p_offered_quantity where user_id=v_sender and item_key=p_offered_item_key;
 insert into public.naija_quest_trades(sender_id,recipient_id,offered_item_key,offered_quantity,requested_item_key,requested_quantity)
 values(v_sender,p_recipient_id,p_offered_item_key,p_offered_quantity,p_requested_item_key,p_requested_quantity) returning id into v_trade;
 return v_trade;
end; $$;

create or replace function public.respond_naija_quest_trade(p_trade_id uuid,p_accept boolean) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_t public.naija_quest_trades%rowtype; v_qty integer;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_t from public.naija_quest_trades where id=p_trade_id for update;
 if not found or v_t.recipient_id<>v_user then raise exception 'Trade not found'; end if;
 if v_t.status<>'pending' then raise exception 'This trade is no longer pending'; end if;
 if p_accept then
  select quantity into v_qty from public.player_quest_inventory where user_id=v_user and item_key=v_t.requested_item_key for update;
  if coalesce(v_qty,0)<v_t.requested_quantity then raise exception 'You do not have enough of the requested item'; end if;
  update public.player_quest_inventory set quantity=quantity-v_t.requested_quantity where user_id=v_user and item_key=v_t.requested_item_key;
  insert into public.player_quest_inventory(user_id,item_key,quantity) values(v_user,v_t.offered_item_key,v_t.offered_quantity)
   on conflict(user_id,item_key) do update set quantity=public.player_quest_inventory.quantity+excluded.quantity;
  insert into public.player_quest_inventory(user_id,item_key,quantity) values(v_t.sender_id,v_t.requested_item_key,v_t.requested_quantity)
   on conflict(user_id,item_key) do update set quantity=public.player_quest_inventory.quantity+excluded.quantity;
  update public.naija_quest_trades set status='accepted',resolved_at=now() where id=p_trade_id;
  return jsonb_build_object('status','accepted');
 else
  insert into public.player_quest_inventory(user_id,item_key,quantity) values(v_t.sender_id,v_t.offered_item_key,v_t.offered_quantity)
   on conflict(user_id,item_key) do update set quantity=public.player_quest_inventory.quantity+excluded.quantity;
  update public.naija_quest_trades set status='declined',resolved_at=now() where id=p_trade_id;
  return jsonb_build_object('status','declined');
 end if;
end; $$;

create or replace function public.cancel_naija_quest_trade(p_trade_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_user uuid:=auth.uid(); v_t public.naija_quest_trades%rowtype;
begin
 if v_user is null then raise exception 'Sign in required'; end if;
 select * into v_t from public.naija_quest_trades where id=p_trade_id for update;
 if not found or v_t.sender_id<>v_user then raise exception 'Trade not found'; end if;
 if v_t.status<>'pending' then raise exception 'This trade is no longer pending'; end if;
 insert into public.player_quest_inventory(user_id,item_key,quantity) values(v_user,v_t.offered_item_key,v_t.offered_quantity)
  on conflict(user_id,item_key) do update set quantity=public.player_quest_inventory.quantity+excluded.quantity;
 update public.naija_quest_trades set status='cancelled',resolved_at=now() where id=p_trade_id;
 return jsonb_build_object('status','cancelled');
end; $$;
revoke all on function public.create_naija_quest_trade(uuid,text,integer,text,integer),public.respond_naija_quest_trade(uuid,boolean),public.cancel_naija_quest_trade(uuid) from public,anon;
grant execute on function public.create_naija_quest_trade(uuid,text,integer,text,integer),public.respond_naija_quest_trade(uuid,boolean),public.cancel_naija_quest_trade(uuid) to authenticated;
