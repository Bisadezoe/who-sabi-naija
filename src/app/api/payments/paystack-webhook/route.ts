import { createHmac, timingSafeEqual } from 'node:crypto';
import { createClient as createSupabaseClient } from '@supabase/supabase-js';
import { NextRequest, NextResponse } from 'next/server';

export const runtime='nodejs';
export async function POST(request:NextRequest){
 const secret=process.env.PAYSTACK_SECRET_KEY;
 if(!secret) return NextResponse.json({error:'Webhook is not configured'},{status:503});
 const raw=await request.text(); const signature=request.headers.get('x-paystack-signature')||'';
 const expected=createHmac('sha512',secret).update(raw).digest('hex');
 const a=Buffer.from(signature,'utf8'),b=Buffer.from(expected,'utf8');
 if(a.length!==b.length||!timingSafeEqual(a,b)) return NextResponse.json({error:'Invalid signature'},{status:401});
 let event:any; try{event=JSON.parse(raw)}catch{return NextResponse.json({error:'Invalid JSON'},{status:400})}
 if(event?.event!=='charge.success') return NextResponse.json({received:true});
 const tx=event?.data; const reference=String(tx?.reference||''); const amount=Number(tx?.amount); const currency=String(tx?.currency||''); const providerRef=String(tx?.id||'');
 if(!reference||!Number.isSafeInteger(amount)||!providerRef) return NextResponse.json({error:'Incomplete transaction payload'},{status:400});
 const url=process.env.NEXT_PUBLIC_SUPABASE_URL; const serviceKey=process.env.SUPABASE_SERVICE_ROLE_KEY;
 if(!url||!serviceKey) return NextResponse.json({error:'Payment verification backend is not configured'},{status:503});
 const db=createSupabaseClient(url,serviceKey,{auth:{persistSession:false,autoRefreshToken:false}});
 const {error}=await db.rpc('verify_naija_paystack_payment',{p_reference:reference,p_amount_kobo:amount,p_currency:currency,p_provider_reference:providerRef});
 if(error) return NextResponse.json({error:'Payment verification failed'},{status:400});
 return NextResponse.json({received:true,verified:true});
}
