"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function setPlayerStateAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const stateName = String(formData.get("stateName") || "");
  const { error } = await supabase.rpc("set_my_naija_state", { p_state_name: stateName });
  if (error) redirect(`/state-wars?error=${encodeURIComponent(error.message)}`);
  redirect(`/state-wars?state=${encodeURIComponent(stateName)}&updated=1`);
}
