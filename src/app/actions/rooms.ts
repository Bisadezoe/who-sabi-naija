"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function createRoomAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const maxPlayers = Number(formData.get("maxPlayers") || 4);
  const { data, error } = await supabase.rpc("create_game_room", { p_max_players: maxPlayers });
  if (error) redirect(`/rooms?error=${encodeURIComponent(error.message)}`);
  const code = data?.[0]?.room_code;
  if (!code) redirect("/rooms?error=Could%20not%20create%20room");
  redirect(`/rooms/${code}`);
}

export async function joinRoomAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const code = String(formData.get("code") || "").trim().toUpperCase();
  const { data, error } = await supabase.rpc("join_game_room", { p_code: code });
  if (error) redirect(`/rooms?error=${encodeURIComponent(error.message)}`);
  const joined = data?.[0]?.room_code;
  if (!joined) redirect("/rooms?error=Could%20not%20join%20room");
  redirect(`/rooms/${joined}`);
}
