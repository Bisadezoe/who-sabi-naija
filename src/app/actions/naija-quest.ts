"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function submitNaijaQuestAnswerAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const missionKey = String(formData.get("missionKey") || "");
  const answer = String(formData.get("answer") || "");
  if (!missionKey || !answer) redirect("/naija-quest?error=Choose+an+answer+first");
  const { data, error } = await supabase.rpc("submit_naija_quest_answer", { p_mission_key: missionKey, p_answer: answer });
  if (error) redirect(`/naija-quest?error=${encodeURIComponent(error.message)}`);
  if (!data?.correct) redirect(`/naija-quest?wrong=1`);
  redirect(`/naija-quest?completed=${encodeURIComponent(String(data.xp_awarded || 0))}`);
}
