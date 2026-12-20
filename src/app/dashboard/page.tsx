import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

const levelName = (level: number) => level >= 50 ? "NAIJA LEGEND" : level >= 30 ? "NATIONAL CHAMPION" : level >= 20 ? "NAIJA EXPLORER" : level >= 10 ? "KNOWLEDGE HUNTER" : level >= 5 ? "STREET SCHOLAR" : "ROOKIE";

export default async function Dashboard() {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login?error=session_expired");

  const { data: profile } = await supabase
    .from("profiles")
    .select("display_name,total_xp,games_played,wins")
    .eq("id", user.id)
    .maybeSingle();

  const name = profile?.display_name || user.email?.split("@")[0] || "Player";
  const xp = profile?.total_xp ?? 0;
  const games = profile?.games_played ?? 0;
  const wins = profile?.wins ?? 0;
  const level = Math.floor(xp / 500) + 1;
  const levelProgress = xp % 500;

  return <main className="universe-shell">
    <aside className="universe-rail">
      <Link className="universe-brand" href="/">N<span>P</span></Link>
      <nav className="rail-nav" aria-label="Main navigation">
        <Link className="rail-link active" href="/dashboard"><span>⌂</span><small>Home</small></Link>
        <Link className="rail-link" href="/games/who-sabi-naija"><span>✦</span><small>Games</small></Link>
        <Link className="rail-link" href="/naija-quest"><span>◈</span><small>Quest</small></Link>
        <Link className="rail-link" href="/rooms"><span>⚔</span><small>Battles</small></Link>
        <Link className="rail-link" href="/tournaments"><span>♜</span><small>Events</small></Link>
        <Link className="rail-link" href="/season"><span>🏆</span><small>Season</small></Link>
        <Link className="rail-link" href="/state-wars"><span>⚑</span><small>State Wars</small></Link>
        <Link className="rail-link" href="/national-league"><span>🏅</span><small>League</small></Link>
        <Link className="rail-link" href="/leaderboard"><span>♛</span><small>Ranks</small></Link>
        <Link className="rail-link" href="/friends"><span>♧</span><small>Squad</small></Link>
        <Link className="rail-link" href="/profile"><span>◎</span><small>Profile</small></Link>
        <Link className="rail-link" href="/feedback"><span>★</span><small>Review</small></Link>
        <Link className="rail-link" href="/install"><span>⬇</span><small>Get App</small></Link>
      </nav>
      <form className="rail-logout" action="/auth/signout" method="post"><button aria-label="Sign out">↗</button></form>
    </aside>

    <div className="universe-main">
      <header className="universe-topbar">
        <div><p className="universe-kicker">THE NAIJA PLAY UNIVERSE</p><p className="universe-season">SEASON 01 <span>·</span> THE FIRST WAVE</p></div>
        <div className="topbar-actions"><span className="online-indicator"><i/> PLAYER ONLINE</span><Link href="/profile" className="top-avatar">{name.slice(0,1).toUpperCase()}</Link></div>
      </header>

      <section className="season-hero">
        <div className="season-copy">
          <div className="season-live"><i/> SEASON 01 · THE FIRST WAVE</div>
          <p className="universe-kicker">THE NAIJA PLAY CHAMPIONSHIP</p>
          <h1>Rise to the <span>crown.</span></h1>
          <p>Every match moves you forward. Earn XP, complete missions, challenge rivals and represent your state in the NAIJA PLAY universe.</p>
          <div className="season-date">✦ YOUR JOURNEY STARTS HERE · NO LIMITS, JUST PLAY</div>
          <div className="welcome-ctas"><Link className="universe-primary" href="/games/who-sabi-naija">⚡ PLAY NOW <b>↗</b></Link><Link className="universe-secondary" href="/tournaments">VIEW CHAMPIONSHIPS</Link></div>
        </div>
        <div className="champion-art" aria-hidden="true">
          <div className="champion-rays"/><div className="champion-halo"/>
          <div className="champion-cup"><i/><b/><span>NP</span></div>
          <div className="champion-plinth"><strong>NAIJA PLAY</strong><small>CHAMPION SERIES</small></div>
          <div className="champion-spark spark-one">✦</div><div className="champion-spark spark-two">✧</div>
        </div>
      </section>

      <section className="player-strip">
        <div className="player-identity"><div className="player-avatar">{name.slice(0,1).toUpperCase()}</div><div><strong>{name}</strong><small>{levelName(level)} · LEVEL {level}</small></div></div>
        <div className="xp-block"><div className="xp-label"><span>LEVEL PROGRESS</span><b>{levelProgress} / 500 XP</b></div><div className="xp-track"><i style={{width:`${levelProgress / 5}%`}}/></div></div>
        <div className="strip-stat"><strong>{xp.toLocaleString()}</strong><small>TOTAL XP</small></div>
        <div className="strip-stat"><strong>{games.toLocaleString()}</strong><small>MATCHES</small></div>
        <div className="strip-stat"><strong>{wins.toLocaleString()}</strong><small>WINS</small></div>
      </section>

      <section className="reward-track-section">
        <div className="section-heading"><div><p className="universe-kicker">SEASON PROGRESSION</p><h2>Your road to glory</h2></div><span className="section-note">LEVEL UP · UNLOCK YOUR LEGACY</span></div>
        <div className="reward-track">
          {[
            {level:1,title:"Rookie",icon:"◈"},{level:5,title:"Street Scholar",icon:"✧"},{level:10,title:"Knowledge Hunter",icon:"✦"},{level:20,title:"Naija Explorer",icon:"♜"},{level:30,title:"National Champion",icon:"♛"},{level:50,title:"Naija Legend",icon:"🏆"}
          ].map((reward) => <div className={`reward-step ${level >= reward.level ? "reward-unlocked" : ""}`} key={reward.level}><div className="reward-node">{reward.icon}</div><strong>{reward.title}</strong><small>LEVEL {reward.level}</small><span>{level >= reward.level ? "UNLOCKED" : "LOCKED"}</span></div>)}
        </div>
      </section>

      <section className="universe-section">
        <div className="section-heading"><div><p className="universe-kicker">CHOOSE YOUR EXPERIENCE</p><h2>Enter the universe</h2></div><span className="section-note">YOUR PLAYGROUND. YOUR RULES.</span></div>
        <div className="mode-grid">
          <Link href="/games/who-sabi-naija" className="mode-card mode-featured"><div className="mode-art art-arena"><span className="art-orbit orbit-one"/><span className="art-orbit orbit-two"/><b>01</b><strong>WHO SABI<br/>NAIJA?</strong><small>THE KNOWLEDGE ARENA</small></div><div className="mode-info"><span className="mode-status live">● PLAYABLE NOW</span><h3>Solo Arena</h3><p>Face the clock. Beat the questions. Prove your Naija knowledge.</p><span className="mode-cta">PLAY NOW <b>↗</b></span></div></Link>
          <Link href="/rooms" className="mode-card"><div className="mode-art art-battle"><span className="crosshair">×</span><b>02</b><strong>1 VS 1<br/>BATTLES</strong><small>CHALLENGE YOUR RIVAL</small></div><div className="mode-info"><span className="mode-status live">● MULTIPLAYER LOBBY</span><h3>Battle Arena</h3><p>Invite a friend, enter a room and settle the score.</p><span className="mode-cta">FIND A BATTLE <b>↗</b></span></div></Link>
          <Link href="/tournaments" className="mode-card"><div className="mode-art art-crown"><span className="crown-shape">♛</span><b>03</b><strong>TOURNAMENT<br/>ARENA</strong><small>RISE THROUGH THE BRACKET</small></div><div className="mode-info"><span className="mode-status">● COMPETITIVE EVENTS</span><h3>Championships</h3><p>Join organised competitions and climb the rankings.</p><span className="mode-cta">VIEW EVENTS <b>↗</b></span></div></Link>
          <Link href="/state-wars" className="mode-card"><div className="mode-art art-ranks"><span className="rank-bars"><i/><i/><i/></span><b>04</b><strong>STATE<br/>WARS</strong><small>REP YOUR PEOPLE</small></div><div className="mode-info"><span className="mode-status">● COMMUNITY RANKS</span><h3>National State Wars</h3><p>Represent your state, contribute XP and climb the national standings.</p><span className="mode-cta">REP YOUR STATE <b>↗</b></span></div></Link>
        <Link href="/national-league" className="mode-card"><div className="mode-art art-ranks"><span className="rank-bars"><i/><i/><i/></span><b>05</b><strong>NATIONAL<br/>LEAGUE</strong><small>BUILD YOUR STATE TEAM</small></div><div className="mode-info"><span className="mode-status">● STATE TEAM COMPETITION</span><h3>National Esports League</h3><p>Create your state team, recruit fellow players and climb the league table.</p><span className="mode-cta">ENTER THE LEAGUE <b>↗</b></span></div></Link>
        </div>
      </section>

      <section className="universe-lower-grid">
        <article className="mission-panel"><div className="section-heading compact"><div><p className="universe-kicker">YOUR NEXT OBJECTIVES</p><h2>Mission board</h2></div><Link href="/missions">ALL MISSIONS ↗</Link></div>
          <div className="mission-row"><div className="mission-icon">✦</div><div className="mission-copy"><strong>First steps</strong><small>Complete your first multiplayer match in the universe.</small><div className="mission-progress"><i style={{width:games > 0 ? "100%" : "0%"}}/></div></div><b className="mission-reward">+100 XP</b><span className="mission-count">{games > 0 ? "1/1" : "0/1"}</span></div>
          <div className="mission-row"><div className="mission-icon">⚔</div><div className="mission-copy"><strong>Battle tested</strong><small>Complete 5 matches and build your record.</small><div className="mission-progress"><i style={{width:`${Math.min(games / 5 * 100,100)}%`}}/></div></div><b className="mission-reward">+250 XP</b><span className="mission-count">{Math.min(games,5)}/5</span></div>
          <div className="mission-row"><div className="mission-icon">♛</div><div className="mission-copy"><strong>Victory run</strong><small>Earn 3 match wins.</small><div className="mission-progress"><i style={{width:`${Math.min(wins / 3 * 100,100)}%`}}/></div></div><b className="mission-reward">+300 XP</b><span className="mission-count">{Math.min(wins,3)}/3</span></div>
          <p className="mission-footnote">Progress is based on verified multiplayer statistics. Claim completed career rewards from the mission board.</p>
        </article>
        <article className="frontier-panel"><p className="universe-kicker">THE ADVENTURE FRONTIER</p><h2>Naija Quest</h2><p>Explore Nigerian locations, solve cultural challenges, earn XP and build your relic collection.</p><div className="frontier-map"><span className="map-node node-a">●</span><span className="map-node node-b">●</span><span className="map-node node-c">●</span><span className="map-route"/></div><Link className="universe-primary quest-launch" href="/naija-quest">ENTER NAIJA QUEST ↗</Link></article>
      </section>
      <footer className="universe-footer"><span>© 2026 WHO SABI NAIJA</span><span className="footer-links"><Link href="/feedback">SEND REVIEW</Link><Link href="/install">INSTALL PWA / APK</Link><span>BUILT FOR THE CULTURE.</span></span></footer>
    </div>
  </main>;
}
