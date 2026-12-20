"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function sendFriendRequestAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const playerId = String(formData.get("playerId") || "");
  const { error } = await supabase.rpc("send_naija_friend_request", { p_player_id: playerId });
  redirect(`/friends?${error ? `error=${encodeURIComponent(error.message)}` : "sent=1"}`);
}

export async function respondFriendRequestAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const requestId = String(formData.get("requestId") || "");
  const accept = String(formData.get("accept") || "false") === "true";
  const { error } = await supabase.rpc("respond_naija_friend_request", { p_request_id: requestId, p_accept: accept });
  redirect(`/friends?${error ? `error=${encodeURIComponent(error.message)}` : accept ? "accepted=1" : "declined=1"}`);
}

export async function friendRematchAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const friendId = String(formData.get("friendId") || "");
  const { data, error } = await supabase.rpc("create_naija_friend_rematch", { p_friend_id: friendId });
  if (error) redirect(`/friends?error=${encodeURIComponent(error.message)}`);
  const code = data?.[0]?.room_code;
  if (!code) redirect("/friends?error=Could%20not%20create%20rematch");
  redirect(`/rooms/${code}`);
}

export async function respondFriendMatchInviteAction(formData: FormData) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const inviteId = String(formData.get("inviteId") || "");
  const accept = String(formData.get("accept") || "false") === "true";
  const { data, error } = await supabase.rpc("respond_naija_match_invite", { p_invite_id: inviteId, p_accept: accept });
  if (error) redirect(`/friends?error=${encodeURIComponent(error.message)}`);
  if (accept && data) redirect(`/rooms/${data}`);
  redirect("/friends?inviteDeclined=1");
}
