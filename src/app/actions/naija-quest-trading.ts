"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
async function authed(){const db=await createClient();const {data:{user}}=await db.auth.getUser();if(!user)redirect("/login");return db;}
export async function createQuestTradeAction(formData:FormData){
 const db=await authed();const recipient=String(formData.get("recipientId")||"").trim();const offered=String(formData.get("offeredItem")||"");const requested=String(formData.get("requestedItem")||"");const oq=Number(formData.get("offeredQuantity"));const rq=Number(formData.get("requestedQuantity"));
 if(!recipient||!offered||!requested||!Number.isInteger(oq)||!Number.isInteger(rq))redirect("/naija-quest/trading?error=Complete+all+trade+details");
 const {error}=await db.rpc("create_naija_quest_trade",{p_recipient_id:recipient,p_offered_item_key:offered,p_offered_quantity:oq,p_requested_item_key:requested,p_requested_quantity:rq});
 redirect(error?`/naija-quest/trading?error=${encodeURIComponent(error.message)}`:"/naija-quest/trading?sent=1");
}
export async function respondQuestTradeAction(formData:FormData){const db=await authed();const id=String(formData.get("tradeId")||"");const accept=String(formData.get("accept")||"")==="yes";const {error}=await db.rpc("respond_naija_quest_trade",{p_trade_id:id,p_accept:accept});redirect(error?`/naija-quest/trading?error=${encodeURIComponent(error.message)}`:"/naija-quest/trading?updated=1");}
export async function cancelQuestTradeAction(formData:FormData){const db=await authed();const id=String(formData.get("tradeId")||"");const {error}=await db.rpc("cancel_naija_quest_trade",{p_trade_id:id});redirect(error?`/naija-quest/trading?error=${encodeURIComponent(error.message)}`:"/naija-quest/trading?updated=1");}
