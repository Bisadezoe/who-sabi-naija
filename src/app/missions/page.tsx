import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { claimMissionAction } from "@/app/actions/progression";

const missions = [
  { key: "first-match", title: "First steps", description: "Play your first multiplayer match in the NAIJA PLAY universe.", target: 1, reward: 100, icon: "✦", metric: "games" as const },
  { key: "five-matches", title: "Battle tested", description: "Complete five multiplayer matches and build your record.", target: 5, reward: 250, icon: "⚔", metric: "games" as const },
  { key: "three-wins", title: "Victory run", description: "Earn three multiplayer match wins.", target: 3, reward: 300, icon: "♛", metric: "wins" as const },
  { key: "ten-matches", title: "Known in the arena", description: "Complete ten multiplayer matches.", target: 10, reward: 500, icon: "◈", metric: "games" as const },
];

type PageProps = { searchParams?: Promise<{ claimed?: string; error?: string }> };

export default async function MissionsPage({ searchParams }: PageProps) {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login?error=session_expired");

  const [{ data: profile }, { data: claims }, { data: achievements }, { data: catalog }, params] = await Promise.all([
    supabase.from("profiles").select("display_name,total_xp,games_played,wins").eq("id", user.id).maybeSingle(),
    supabase.from("player_mission_claims").select("mission_key,xp_awarded,claimed_at").eq("user_id", user.id),
    supabase.from("player_achievements").select("achievement_key,unlocked_at").eq("user_id", user.id),
    supabase.from("naija_achievement_catalog").select("achievement_key,title,description,icon,sort_order").order("sort_order"),
    searchParams ?? Promise.resolve({} as { claimed?: string; error?: string }),
  ]);
  const games = profile?.games_played ?? 0;
  const wins = profile?.wins ?? 0;
  const claimed = new Set((claims ?? []).map((item) => item.mission_key));
  const unlocked = new Set((achievements ?? []).map((item) => item.achievement_key));
  const xp = profile?.total_xp ?? 0;

  return <main className="universe-shell mission-page">
    <aside className="universe-rail"><Link className="universe-brand" href="/">N<span>P</span></Link><nav className="rail-nav" aria-label="Main navigation"><Link className="rail-link" href="/dashboard"><span>⌂</span><small>Home</small></Link><Link className="rail-link" href="/games/who-sabi-naija"><span>✦</span><small>Games</small></Link><Link className="rail-link" href="/rooms"><span>⚔</span><small>Battles</small></Link><Link className="rail-link active" href="/missions"><span>◇</span><small>Missions</small></Link><Link className="rail-link" href="/profile"><span>◎</span><small>Profile</small></Link></nav></aside>
    <div className="universe-main">
      <header className="universe-topbar"><div><p className="universe-kicker">PLAYER PROGRESSION</p><p className="universe-season">MISSION CONTROL</p></div><Link className="universe-secondary" href="/dashboard">← BACK TO UNIVERSE</Link></header>
      <section className="mission-page-hero"><p className="universe-kicker">YOUR JOURNEY. YOUR LEGACY.</p><h1>Mission <span>board.</span></h1><p>Complete career objectives, claim verified XP rewards and collect achievements as your multiplayer record grows.</p><div className="mission-summary"><div><strong>{xp.toLocaleString()}</strong><small>TOTAL XP</small></div><div><strong>{games}</strong><small>MATCHES</small></div><div><strong>{wins}</strong><small>WINS</small></div><div><strong>{unlocked.size}</strong><small>BADGES</small></div></div></section>
      {params.claimed === "1" && <p className="progress-notice success" role="status">Mission reward claimed. Your XP total has been updated.</p>}
      {params.error && <p className="progress-notice error" role="alert">{params.error}</p>}
      <div className="progress-section-title"><div><p className="universe-kicker">CAREER OBJECTIVES</p><h2>Earn your rewards</h2></div><span>ONE-TIME CLAIMS</span></div>
      <section className="mission-page-grid">{missions.map((m) => {
        const current = Math.min(m.metric === "games" ? games : wins, m.target);
        const done = current >= m.target;
        const hasClaimed = claimed.has(m.key);
        return <article className="mission-large-card" key={m.key}>
          <div className="mission-large-top"><span className="mission-icon">{m.icon}</span><span className={hasClaimed ? "mission-done" : done ? "mission-ready" : "mission-active"}>{hasClaimed ? "REWARD CLAIMED" : done ? "READY TO CLAIM" : "IN PROGRESS"}</span></div>
          <h2>{m.title}</h2><p>{m.description}</p>
          <div className="mission-large-progress"><div><span>PROGRESS</span><b>{current}/{m.target}</b></div><div className="xp-track"><i style={{ width: `${current / m.target * 100}%` }} /></div></div>
          <div className="mission-large-bottom"><span>XP REWARD</span><b>+{m.reward} XP</b></div>
          {hasClaimed ? <div className="mission-claim-state">✓ Added to your player profile</div> : done ? <form action={claimMissionAction}><input type="hidden" name="missionKey" value={m.key}/><button className="mission-claim-button" type="submit">CLAIM {m.reward} XP ↗</button></form> : <div className="mission-locked">Complete the objective to unlock your reward.</div>}
        </article>;
      })}</section>
      <div className="progress-section-title achievements-heading"><div><p className="universe-kicker">PROOF OF YOUR PROGRESS</p><h2>Achievement collection</h2></div><span>{unlocked.size}/{catalog?.length ?? 0} UNLOCKED</span></div>
      <section className="achievement-grid">{(catalog ?? []).map((achievement) => {
        const has = unlocked.has(achievement.achievement_key);
        return <article className={`achievement-card ${has ? "unlocked" : "locked"}`} key={achievement.achievement_key}><span className="achievement-icon">{has ? achievement.icon : "?"}</span><div><strong>{achievement.title}</strong><p>{achievement.description}</p></div><small>{has ? "UNLOCKED" : "LOCKED"}</small></article>;
      })}</section>
      <p className="mission-disclaimer">Career mission rewards are awarded once per account by a server-side Supabase function. Achievement unlocks are triggered by trusted profile progression, not browser-submitted scores. These career missions currently track completed multiplayer matches; solo practice is not yet included.</p>
    </div>
  </main>;
}
