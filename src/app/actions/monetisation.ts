"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

async function startPaystackCheckout(order: any, email: string) {
 const secret=process.env.PAYSTACK_SECRET_KEY;
 const base=(process.env.NEXT_PUBLIC_SITE_URL||'').replace(/\/$/,'');
 if(!secret || !base) redirect('/wallet?error=Payment+gateway+is+not+configured.+Contact+the+platform+administrator');
 const response=await fetch('https://api.paystack.co/transaction/initialize',{method:'POST',headers:{Authorization:`Bearer ${secret}`,'Content-Type':'application/json'},body:JSON.stringify({email,amount:order.amount_kobo,reference:order.reference,currency:'NGN',callback_url:`${base}/wallet/payment-return`,metadata:{naija_play_order_id:order.id}}),cache:'no-store'});
 const payload=await response.json().catch(()=>null);
 if(!response.ok || !payload?.status || !payload?.data?.authorization_url) redirect('/wallet?error=Unable+to+initialize+checkout.+Please+try+again');
 redirect(payload.data.authorization_url);
}
export async function createWalletTopupAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const naira=Number(formData.get('amountNaira'));
 if(!Number.isSafeInteger(naira)||naira<100||naira>1000000) redirect('/wallet?error=Enter+an+amount+between+NGN+100+and+NGN+1%2C000%2C000');
 const {data,error}=await db.rpc('create_naija_payment_order',{p_order_type:'wallet_topup',p_amount_kobo:naira*100,p_plan_id:null,p_tournament_id:null});
 if(error||!data) redirect(`/wallet?error=${encodeURIComponent(error?.message||'Could not create order')}`);
 await startPaystackCheckout(data,user.email||'');
}
export async function createMembershipOrderAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const plan=String(formData.get('planId')||''); if(!['rookie_plus','champion'].includes(plan)) redirect('/wallet?error=Invalid+membership+plan');
 const {data,error}=await db.rpc('create_naija_payment_order',{p_order_type:'premium_membership',p_amount_kobo:0,p_plan_id:plan,p_tournament_id:null});
 if(error||!data) redirect(`/wallet?error=${encodeURIComponent(error?.message||'Could not create order')}`);
 await startPaystackCheckout(data,user.email||'');
}
export async function reconcilePaymentAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const id=String(formData.get('orderId')||''); const outcome=String(formData.get('outcome')||''); const ref=String(formData.get('providerReference')||'');
 if(!id||!['paid','failed'].includes(outcome)) redirect('/admin/payments?error=Invalid+reconciliation+request');
 const {error}=await db.rpc('admin_reconcile_naija_payment',{p_order_id:id,p_outcome:outcome,p_provider_reference:ref});
 redirect(error?`/admin/payments?error=${encodeURIComponent(error.message)}`:'/admin/payments?reconciled=1');
}
