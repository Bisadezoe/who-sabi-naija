-- Build 075: Paystack checkout and signed, idempotent server-side verification.
create unique index if not exists naija_payment_orders_provider_reference_uidx
 on public.naija_payment_orders(provider_reference) where provider_reference is not null;

create or replace function public.verify_naija_paystack_payment(
 p_reference text,p_amount_kobo bigint,p_currency text,p_provider_reference text
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_order public.naija_payment_orders%rowtype; v_days integer;
begin
 if coalesce(auth.role(),'')<>'service_role' then raise exception 'Trusted payment verifier required'; end if;
 if nullif(trim(coalesce(p_reference,'')),'') is null or nullif(trim(coalesce(p_provider_reference,'')),'') is null then raise exception 'Missing transaction reference'; end if;
 select * into v_order from public.naija_payment_orders where reference=p_reference for update;
 if not found then raise exception 'Payment order not found'; end if;
 if v_order.status='paid' then
   if v_order.provider_reference=p_provider_reference then return jsonb_build_object('verified',true,'already_processed',true); end if;
   raise exception 'Order already paid with a different provider transaction';
 end if;
 if v_order.status<>'pending' then raise exception 'Payment order is not pending'; end if;
 if p_amount_kobo<>v_order.amount_kobo or p_currency<>'NGN' or v_order.currency<>'NGN' then raise exception 'Transaction amount or currency mismatch'; end if;
 update public.naija_payment_orders set status='paid',provider='paystack',provider_reference=p_provider_reference,verified_at=now() where id=v_order.id;
 if v_order.order_type='wallet_topup' then
   insert into public.naija_wallet_ledger(player_id,entry_type,amount_kobo,reference,description,payment_order_id)
   values(v_order.player_id,'topup',v_order.amount_kobo,'PAY-'||v_order.id::text,'Paystack wallet top-up · '||v_order.reference,v_order.id)
   on conflict(reference) do nothing;
 elsif v_order.order_type='premium_membership' then
   select duration_days into v_days from public.naija_membership_plans where id=v_order.plan_id and active;
   if v_days is null then raise exception 'Membership plan is unavailable'; end if;
   insert into public.naija_player_memberships(player_id,plan_id,starts_at,expires_at,payment_order_id)
   values(v_order.player_id,v_order.plan_id,now(),now()+make_interval(days=>v_days),v_order.id)
   on conflict(player_id) do update set plan_id=excluded.plan_id,starts_at=now(),expires_at=greatest(public.naija_player_memberships.expires_at,now())+make_interval(days=>v_days),payment_order_id=excluded.payment_order_id,updated_at=now();
 elsif v_order.order_type='tournament_entry' then
   raise exception 'Tournament entry payments are not enabled';
 end if;
 return jsonb_build_object('verified',true,'already_processed',false);
end; $$;
revoke all on function public.verify_naija_paystack_payment(text,bigint,text,text) from public,anon,authenticated;
grant execute on function public.verify_naija_paystack_payment(text,bigint,text,text) to service_role;
