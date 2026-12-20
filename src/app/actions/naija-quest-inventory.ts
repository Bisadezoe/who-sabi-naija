"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
async function authed(){const db=await createClient();const {data:{user}}=await db.auth.getUser();if(!user)redirect("/login");return db;}
export async function claimQuestStarterKitAction(){const db=await authed();const {error}=await db.rpc("claim_naija_quest_starter_kit");redirect(error?`/naija-quest/inventory?error=${encodeURIComponent(error.message)}`:"/naija-quest/inventory?claimed=1");}
export async function equipQuestItemAction(formData:FormData){const db=await authed();const key=String(formData.get("itemKey")||"");const {error}=await db.rpc("equip_naija_quest_item",{p_item_key:key});redirect(error?`/naija-quest/inventory?error=${encodeURIComponent(error.message)}`:"/naija-quest/inventory?equipped=1");}
export async function useQuestPotionAction(){const db=await authed();const {error}=await db.rpc("use_naija_quest_potion");redirect(error?`/naija-quest/battle?error=${encodeURIComponent(error.message)}`:"/naija-quest/battle?result=potion-used");}
