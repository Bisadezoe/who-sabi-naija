import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { createRoomAction, joinRoomAction } from "@/app/actions/rooms";

export default async function Rooms({ searchParams }: { searchParams: Promise<{ error?: string }> }) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const params = await searchParams;
  const { data: rooms } = await supabase.from("game_rooms")
    .select("id,code,game_slug,max_players,created_at,host_id")
    .eq("status", "waiting").order("created_at", { ascending: false }).limit(20);
  const roomIds = (rooms || []).map(room => room.id);
  const { data: members } = roomIds.length ? await supabase.from("game_room_players").select("room_id,player_id").in("room_id", roomIds) : { data: [] };
  const counts = new Map<string, number>();
  (members || []).forEach(member => counts.set(member.room_id, (counts.get(member.room_id) || 0) + 1));

  return <main className="shell dashboard">
    <nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href="/dashboard">Dashboard ↗</Link></nav>
    <section className="welcome"><p className="eyebrow">MULTIPLAYER ARENA · BUILD 007</p><h1>Find your <span>people.</span></h1><p className="muted">Create a private room and invite friends with a six-character code, or join an open room.</p></section>
    {params.error && <p className="form-message error" role="alert">{params.error}</p>}
    <div className="dashboard-grid">
      <article className="panel"><p className="eyebrow">HOST A MATCH</p><h2>Create a room</h2><p className="muted">You become the host. Share the room code with friends.</p>
        <form action={createRoomAction} className="room-form"><label>Maximum players<select name="maxPlayers" defaultValue="4"><option value="2">2 players</option><option value="4">4 players</option><option value="6">6 players</option><option value="8">8 players</option></select></label><button className="primary-button">Create private room ↗</button></form>
      </article>
      <article className="panel"><p className="eyebrow">JOIN A MATCH</p><h2>Have a room code?</h2><p className="muted">Enter the six-character invite code.</p>
        <form action={joinRoomAction} className="room-form"><label>Room code<input name="code" minLength={6} maxLength={6} pattern="[A-Za-z0-9]{6}" placeholder="ABC123" required /></label><button className="secondary-button">Join room →</button></form>
      </article>
    </div>
    <section className="panel room-list"><p className="eyebrow">OPEN ROOMS</p><h2>Jump into a game</h2>
      {!rooms?.length ? <p className="muted">No open rooms right now. Create one and invite your people.</p> : <div className="room-items">{rooms.map(room => <div className="room-item" key={room.id}><div><strong>{room.code}</strong><p className="muted">WHO SABI NAIJA? · {counts.get(room.id) || 0}/{room.max_players} players</p></div><form action={joinRoomAction}><input type="hidden" name="code" value={room.code}/><button className="secondary-button">Join ↗</button></form></div>)}</div>}
    </section>
  </main>;
}
