import Link from "next/link";
import { notFound, redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import RoomMatch from "@/components/RoomMatch";
export default async function MatchPage({ params }: { params: Promise<{ code: string }> }) {
  const { code: raw } = await params; const code = raw.toUpperCase();
  const supabase = await createClient(); const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const { data: room } = await supabase.from("game_rooms").select("id,host_id,status").eq("code",code).maybeSingle();
  if (!room) notFound();
  const { data: member } = await supabase.from("game_room_players").select("player_id").eq("room_id",room.id).eq("player_id",user.id).maybeSingle();
  if (!member) redirect("/rooms");
  return <main className="shell game-shell"><nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href={`/rooms/${code}`}>← Match room</Link></nav><RoomMatch roomId={room.id} code={code} userId={user.id} hostId={room.host_id}/></main>;
}
