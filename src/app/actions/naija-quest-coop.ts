"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
export async function startCoopBossAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const boss=String(formData.get("bossKey")||""); const {error}=await db.rpc("start_naija_quest_coop_battle",{p_boss_key:boss});
 redirect(error?`/naija-quest/co-op-battle?error=${encodeURIComponent(error.message)}`:"/naija-quest/co-op-battle?started=1");
}
export async function playCoopTurnAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const action=String(formData.get("action")||""); const {data,error}=await db.rpc("play_naija_quest_coop_turn",{p_action:action,p_role:null});
 redirect(error?`/naija-quest/co-op-battle?error=${encodeURIComponent(error.message)}`:`/naija-quest/co-op-battle?result=${encodeURIComponent(data?.status||"active")}&xp=${encodeURIComponent(String(data?.xp_awarded||0))}`);
}
