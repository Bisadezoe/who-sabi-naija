import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export default async function PlayerProfile() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");

  const [{ data: profile, error }, { data: earned }, { data: catalog }] = await Promise.all([
    supabase.from("profiles").select("display_name,total_xp,games_played,wins,created_at,bio").eq("id", user.id).maybeSingle(),
    supabase.from("player_achievements").select("achievement_key,unlocked_at").eq("user_id", user.id),
    supabase.from("naija_achievement_catalog").select("achievement_key,title,description,icon").order("sort_order"),
  ]);
  const xp = profile?.total_xp || 0;
  const level = Math.floor(xp / 500) + 1;
  const progress = xp % 500;
  const unlocked = new Set((earned ?? []).map((item) => item.achievement_key));

  return <main className="shell dashboard">
    <nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href="/dashboard">Universe ↗</Link></nav>
    <section className="welcome"><p className="eyebrow">PLAYER IDENTITY</p><h1>{profile?.display_name || "Player"}<span>.</span></h1><p className="muted">{user.email}</p></section>
    {error || !profile ? <p className="muted">Profile unavailable. Please try again.</p> : <>
      <section className="panel"><p className="eyebrow">PLAYER LEVEL</p><div className="level-line"><strong>LEVEL {level}</strong><span>{xp.toLocaleString()} XP TOTAL</span></div><div className="progress-track"><span style={{ width: `${progress / 5}%` }}/></div><p className="muted small">{500 - progress} XP to Level {level + 1}</p><div className="profile-stats"><div><strong>{xp.toLocaleString()}</strong><small>Total XP</small></div><div><strong>{profile.games_played}</strong><small>Games</small></div><div><strong>{profile.wins}</strong><small>Wins</small></div></div><p className="muted small">Member since {new Date(profile.created_at).toLocaleDateString()}</p></section>
      <section className="panel profile-achievements"><div className="section-heading compact"><div><p className="universe-kicker">YOUR TROPHY CASE</p><h2>Achievements</h2></div><span>{unlocked.size}/{catalog?.length ?? 0} UNLOCKED</span></div>{!catalog?.length ? <p className="muted small">Achievement collection will appear after migration 009 is applied.</p> : <div className="achievement-grid">{catalog.map((badge) => { const has = unlocked.has(badge.achievement_key); return <article className={`achievement-card ${has ? "unlocked" : "locked"}`} key={badge.achievement_key}><span className="achievement-icon">{has ? badge.icon : "?"}</span><div><strong>{badge.title}</strong><p>{badge.description}</p></div><small>{has ? "UNLOCKED" : "LOCKED"}</small></article>; })}</div>}</section>
      <div className="quick-links"><Link className="secondary-button" href="/missions">Mission board ↗</Link><Link className="secondary-button" href="/history">Match history ↗</Link><Link className="secondary-button" href="/leaderboard">Global leaderboard ↗</Link><Link className="secondary-button" href="/tournaments">Tournaments ↗</Link><Link className="secondary-button" href="/friends">Friends & rivalries ↗</Link></div>
    </>}
  </main>;
}
