"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function createTournamentAction(formData: FormData) {
 const supabase = await createClient();
 const { data: { user } } = await supabase.auth.getUser();
 if (!user) redirect("/login");
 const title=String(formData.get("title")||"").trim();
 const description=String(formData.get("description")||"").trim();
 const maxPlayers=Number(formData.get("maxPlayers")||16);
 const starts=String(formData.get("startsAt")||"");
 const startsAt=new Date(starts);
 if (!starts || Number.isNaN(startsAt.getTime())) redirect("/tournaments?error=Choose%20a%20valid%20start%20time");
 const {data,error}=await supabase.rpc("create_naija_tournament",{p_title:title,p_description:description,p_max_players:maxPlayers,p_starts_at:startsAt.toISOString()});
 if(error) redirect(`/tournaments?error=${encodeURIComponent(error.message)}`);
 redirect(`/tournaments?created=${data}`);
}
export async function joinTournamentAction(formData: FormData) {
 const supabase=await createClient();
 const {data:{user}}=await supabase.auth.getUser();
 if(!user) redirect("/login");
 const id=String(formData.get("tournamentId")||"");
 const {error}=await supabase.rpc("join_naija_tournament",{p_tournament_id:id});
 if(error) redirect(`/tournaments?error=${encodeURIComponent(error.message)}`);
 redirect("/tournaments?joined=1");
}
export async function cancelTournamentAction(formData: FormData) {
 const supabase=await createClient();
 const {data:{user}}=await supabase.auth.getUser();
 if(!user) redirect("/login");
 const id=String(formData.get("tournamentId")||"");
 const {error}=await supabase.rpc("cancel_naija_tournament",{p_tournament_id:id});
 if(error) redirect(`/tournaments?error=${encodeURIComponent(error.message)}`);
 redirect("/tournaments?cancelled=1");
}
