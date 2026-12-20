"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
export async function selectQuestCharacterAction(formData:FormData){
 const supabase=await createClient(); const {data:{user}}=await supabase.auth.getUser(); if(!user) redirect("/login");
 const key=String(formData.get("characterKey")||""); const {error}=await supabase.rpc("select_naija_quest_character",{p_character_key:key});
 redirect(error?`/naija-quest?storyError=${encodeURIComponent(error.message)}`:"/naija-quest?character=selected");
}
export async function resolveQuestEncounterAction(formData:FormData){
 const supabase=await createClient(); const {data:{user}}=await supabase.auth.getUser(); if(!user) redirect("/login");
 const encounter=String(formData.get("encounterKey")||""); const choice=String(formData.get("choiceId")||"");
 const {data,error}=await supabase.rpc("resolve_naija_quest_encounter",{p_encounter_key:encounter,p_choice_id:choice});
 redirect(error?`/naija-quest?storyError=${encodeURIComponent(error.message)}`:`/naija-quest?story=${encodeURIComponent(data?.reward_item||"Reward unlocked")}`);
}
