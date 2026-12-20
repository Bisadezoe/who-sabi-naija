"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
export async function claimDailyRewardAction() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const { error } = await supabase.rpc("claim_naija_daily_checkin");
  if (error) redirect(`/season?error=${encodeURIComponent(error.message)}`);
  redirect("/season?claimed=1");
}
