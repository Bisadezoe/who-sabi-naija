"use server";
import {redirect} from "next/navigation";
import {createClient} from "@/lib/supabase/server";
async function client(){const db=await createClient();const {data:{user}}=await db.auth.getUser();if(!user)redirect("/login");return db;}
export async function claimQuestMaterialsAction(){const db=await client();const {error}=await db.rpc("claim_naija_quest_material_bundle");redirect(error?`/naija-quest/crafting?error=${encodeURIComponent(error.message)}`:"/naija-quest/crafting?claimed=1");}
export async function craftQuestItemAction(formData:FormData){const db=await client();const recipe=String(formData.get("recipeKey")||"");const {error}=await db.rpc("craft_naija_quest_item",{p_recipe_key:recipe});redirect(error?`/naija-quest/crafting?error=${encodeURIComponent(error.message)}`:"/naija-quest/crafting?crafted=1");}
