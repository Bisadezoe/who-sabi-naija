import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { setPlayerStateAction } from "@/app/actions/state-wars";

const states = [
  "Abia","Adamawa","Akwa Ibom","Anambra","Bauchi","Bayelsa","Benue","Borno",
  "Cross River","Delta","Ebonyi","Edo","Ekiti","Enugu","Federal Capital Territory",
  "Gombe","Imo","Jigawa","Kaduna","Kano","Katsina","Kebbi","Kogi","Kwara",
  "Lagos","Nasarawa","Niger","Ogun","Ondo","Osun","Oyo","Plateau","Rivers",
  "Sokoto","Taraba","Yobe","Zamfara",
];

type PageProps = { searchParams?: Promise<{ state?: string; updated?: string; error?: string }> };

export default async function StateWarsPage({ searchParams }: PageProps) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login?error=session_expired");
  const params = await (searchParams ?? Promise.resolve({} as { state?: string; updated?: string; error?: string }));
  const [{ data: profile }, { data: statesData, error: rankingError }] = await Promise.all([
    supabase.from("profiles").select("display_name,state_name").eq("id", user.id).maybeSingle(),
    supabase.rpc("get_naija_state_wars"),
  ]);
  const selectedState = states.includes(params.state || "") ? params.state! : profile?.state_name || "";
  const { data: players, error: playersError } = selectedState
    ? await supabase.rpc("get_naija_state_players", { p_state_name: selectedState })
    : { data: [], error: null };
  const myState = profile?.state_name || "";
  const totalPlayers = (statesData ?? []).reduce((sum: number, row: { player_count: number }) => sum + Number(row.player_count), 0);
  const totalXp = (statesData ?? []).reduce((sum: number, row: { total_xp: number }) => sum + Number(row.total_xp), 0);

  return <main className="universe-shell state-wars-page">
    <aside className="universe-rail"><Link className="universe-brand" href="/">N<span>P</span></Link><nav className="rail-nav" aria-label="Main navigation"><Link className="rail-link" href="/dashboard"><span>⌂</span><small>Home</small></Link><Link className="rail-link" href="/games/who-sabi-naija"><span>✦</span><small>Games</small></Link><Link className="rail-link" href="/rooms"><span>⚔</span><small>Battles</small></Link><Link className="rail-link active" href="/state-wars"><span>♜</span><small>State Wars</small></Link><Link className="rail-link" href="/leaderboard"><span>♛</span><small>Ranks</small></Link><Link className="rail-link" href="/profile"><span>◎</span><small>Profile</small></Link></nav></aside>
    <div className="universe-main">
      <header className="universe-topbar"><div><p className="universe-kicker">NATIONAL COMPETITION</p><p className="universe-season">SEASON 01 · STATE WARS</p></div><Link className="universe-secondary" href="/dashboard">← BACK TO UNIVERSE</Link></header>
      <section className="state-hero"><p className="universe-kicker">36 STATES. ONE FCT. ONE NATION.</p><h1>Rep your <span>state.</span></h1><p>Choose your home state, earn XP in the arena and help your state climb the national standings. Rankings are based on the combined XP of registered players.</p><div className="state-summary"><div><strong>{(statesData ?? []).length}</strong><small>STATES ON THE BOARD</small></div><div><strong>{totalPlayers.toLocaleString()}</strong><small>REGISTERED PLAYERS</small></div><div><strong>{totalXp.toLocaleString()}</strong><small>COMBINED XP</small></div></div></section>
      {params.updated === "1" && <p className="progress-notice success" role="status">Your state affiliation has been updated.</p>}
      {params.error && <p className="progress-notice error" role="alert">{params.error}</p>}
      {rankingError && <p className="progress-notice error">State Wars is not active yet. Apply migration 011 in Supabase.</p>}
      <section className="panel state-select-panel"><div><p className="universe-kicker">YOUR NATIONAL IDENTITY</p><h2>{myState ? `Representing ${myState}` : "Choose your state"}</h2><p className="muted">Your selection determines the state leaderboard you contribute to. State changes are limited to once every 30 days.</p></div><form action={setPlayerStateAction} className="state-select-form"><label htmlFor="stateName">SELECT STATE / FCT</label><select id="stateName" name="stateName" defaultValue={myState} required><option value="" disabled>Choose your state</option>{states.map((state) => <option value={state} key={state}>{state}</option>)}</select><button className="universe-primary" type="submit">{myState ? "UPDATE STATE" : "JOIN YOUR STATE"} ↗</button></form></section>
      <section className="state-content-grid"><article className="panel"><div className="section-heading compact"><div><p className="universe-kicker">NATIONAL SCOREBOARD</p><h2>State standings</h2></div><span>RANKED BY XP</span></div><div className="state-ranking-list">{(statesData ?? []).length === 0 ? <p className="muted small">No states have players yet. Be the first to represent yours.</p> : (statesData ?? []).map((state: { state_name: string; player_count: number; total_xp: number; total_wins: number; total_matches: number; state_rank: number }) => <Link className={`state-ranking-row ${state.state_name === myState ? "your-state" : ""}`} href={`/state-wars?state=${encodeURIComponent(state.state_name)}`} key={state.state_name}><b className="state-rank">{String(state.state_rank).padStart(2,"0")}</b><span className="state-name">{state.state_name}{state.state_name === myState ? <small>YOUR STATE</small> : null}<i><em style={{ width: `${totalXp ? Math.max(2, Number(state.total_xp) / totalXp * 100) : 0}%` }}/></i></span><span className="state-xp"><strong>{Number(state.total_xp).toLocaleString()}</strong><small>{Number(state.player_count).toLocaleString()} PLAYERS</small></span></Link>)}</div></article>
      <article className="panel state-player-panel"><div className="section-heading compact"><div><p className="universe-kicker">STATE SQUAD</p><h2>{selectedState || "Choose a state"}</h2></div><span>TOP 100</span></div>{!selectedState ? <p className="muted small">Select a state from the national standings or choose your state above to see its players.</p> : playersError ? <p className="muted small">Player rankings are unavailable. Apply migration 011.</p> : !players?.length ? <p className="muted small">No players have joined {selectedState} yet.</p> : <div className="state-player-list">{players.map((player: { player_id: string; display_name: string; total_xp: number; wins: number; games_played: number; player_rank: number }) => <div className={`state-player-row ${player.player_id === user.id ? "you" : ""}`} key={player.player_id}><b>{String(player.player_rank).padStart(2,"0")}</b><span>{player.display_name}{player.player_id === user.id ? " · YOU" : ""}<small>{player.games_played} matches · {player.wins} wins</small></span><strong>{Number(player.total_xp).toLocaleString()} XP</strong></div>)}</div>}</article></section>
      <p className="state-footnote">State standings aggregate the current XP, wins and match totals of players who selected each state. This is a lifetime leaderboard, not a seasonal reset. State affiliation can be changed from this page.</p>
    </div>
  </main>;
}
