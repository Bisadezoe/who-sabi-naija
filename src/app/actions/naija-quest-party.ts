"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function createQuestPartyAction() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const { data, error } = await supabase.rpc("create_naija_quest_party");
  if (error) redirect(`/naija-quest/party?error=${encodeURIComponent(error.message)}`);
  redirect(`/naija-quest/party?created=${encodeURIComponent(String(data || ""))}`);
}

export async function joinQuestPartyAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const code = String(formData.get("partyCode") || "").trim().toUpperCase();
  const { error } = await supabase.rpc("join_naija_quest_party", { p_party_code: code });
  if (error) redirect(`/naija-quest/party?error=${encodeURIComponent(error.message)}`);
  redirect("/naija-quest/party?joined=1");
}

export async function leaveQuestPartyAction() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const { error } = await supabase.rpc("leave_naija_quest_party");
  if (error) redirect(`/naija-quest/party?error=${encodeURIComponent(error.message)}`);
  redirect("/naija-quest/party?left=1");
}

export async function submitQuestPartyMissionAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const missionKey = String(formData.get("missionKey") || "").trim();
  const answer = String(formData.get("answer") || "").trim();
  if (!missionKey || !answer) redirect("/naija-quest/party?error=Choose+an+answer+first");
  const { data, error } = await supabase.rpc("submit_naija_quest_party_mission", { p_mission_key: missionKey, p_answer: answer });
  if (error) redirect(`/naija-quest/party?error=${encodeURIComponent(error.message)}`);
  if (!data?.correct) redirect("/naija-quest/party?wrong=1");
  redirect(`/naija-quest/party?missionComplete=${encodeURIComponent(String(data.xp_per_player || 0))}`);
}
