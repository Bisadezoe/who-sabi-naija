import Link from "next/link";
import { notFound, redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import RoomLive from "@/components/RoomLive";
export default async function RoomPage({ params }: { params: Promise<{ code: string }> }) {
 const {code:rawCode}=await params; const code=rawCode.toUpperCase(); const supabase=await createClient(); const {data:{user}}=await supabase.auth.getUser(); if(!user)redirect("/login");
 const {data:room}=await supabase.from("game_rooms").select("id,code,status,max_players,host_id,game_slug").eq("code",code).maybeSingle(); if(!room)notFound();
 const {data:players}=await supabase.from("game_room_players").select("player_id,joined_at,is_ready").eq("room_id",room.id).order("joined_at"); const ids=(players||[]).map(p=>p.player_id); const {data:profiles}=ids.length?await supabase.from("profiles").select("id,display_name").in("id",ids):{data:[]}; const names=new Map((profiles||[]).map(p=>[p.id,p.display_name])); const member=ids.includes(user.id); if(!member&&room.status==="waiting")redirect("/rooms?error=Join%20the%20room%20before%20opening%20it");
 const initialPlayers=(players||[]).map(p=>({...p,display_name:names.get(p.player_id)||"Player"}));
 return <main className="shell dashboard"><nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href="/rooms">← Lobby</Link></nav><section className="welcome"><p className="eyebrow">LIVE PRIVATE MATCH</p><h1>Room <span>{room.code}</span></h1><p className="muted">Invite your friends with this six-character code. Player updates appear automatically.</p></section><section className="panel"><div className="room-code">{room.code}</div><p className="eyebrow">MATCH LOBBY</p><RoomLive roomId={room.id} roomCode={room.code} hostId={room.host_id} currentUserId={user.id} maxPlayers={room.max_players} initialStatus={room.status} initialPlayers={initialPlayers}/><Link className="secondary-button" href="/rooms">Back to lobby</Link></section></main>;
}
