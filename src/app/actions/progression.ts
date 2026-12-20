"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function claimMissionAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");

  const missionKey = String(formData.get("missionKey") || "");
  const allowed = new Set(["first-match", "five-matches", "three-wins", "ten-matches"]);
  if (!allowed.has(missionKey)) redirect("/missions?error=Unknown%20mission");

  const { error } = await supabase.rpc("claim_naija_mission", { p_mission_key: missionKey });
  if (error) redirect(`/missions?error=${encodeURIComponent(error.message)}`);
  redirect("/missions?claimed=1");
}
