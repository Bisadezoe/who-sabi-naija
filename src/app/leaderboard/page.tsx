import Link from "next/link";
import { createClient } from "@/lib/supabase/server";

export default async function Leaderboard() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  const { data: players, error } = await supabase.from("profiles")
    .select("id,display_name,total_xp,games_played,wins")
    .order("total_xp", { ascending: false }).order("wins", { ascending: false }).limit(50);
  return <main className="shell dashboard"><nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href={user ? "/dashboard" : "/login"}>Dashboard ↗</Link></nav>
    <section className="welcome"><p className="eyebrow">THE HALL OF FAME</p><h1>Top <span>players.</span></h1><p className="muted">The community leaderboard ranks players by XP, then wins.</p></section>
    <section className="panel"><div className="leaderboard-head"><span>RANK / PLAYER</span><span>WINS</span><span>XP</span></div>
      {error ? <p className="muted">Leaderboard is unavailable. Apply the database migrations and try again.</p> : !players?.length ? <p className="muted">No players have earned XP yet. Be among the first to compete.</p> : players.map((player, index) => <div className={`leaderboard-row ${player.id === user?.id ? "you" : ""}`} key={player.id}><div className="leader-player"><b className="rank">{String(index + 1).padStart(2, "0")}</b><span>{player.display_name}{player.id === user?.id ? " · YOU" : ""}<small>{player.games_played} games played</small></span></div><strong>{player.wins}</strong><strong>{player.total_xp.toLocaleString()}</strong></div>)}
    </section><p className="fine-print">Leaderboard values come from player profiles. Multiplayer XP and wins are updated by the server-authoritative match engine after a completed match.</p></main>;
}
