import Link from "next/link";

const modes = [
  { number: "01", title: "WHO SABI NAIJA?", detail: "The knowledge arena", href: "/games/who-sabi-naija", status: "PLAY NOW" },
  { number: "02", title: "1 VS 1 BATTLES", detail: "Challenge your people", href: "/login?next=%2Frooms", status: "MULTIPLAYER" },
  { number: "03", title: "TOURNAMENTS", detail: "Rise through the bracket", href: "/login?next=%2Ftournaments", status: "COMPETE" },
  { number: "04", title: "PLAYER RANKS", detail: "Build your reputation", href: "/login?next=%2Fleaderboard", status: "CLIMB" },
];

export default function Home() {
  return <main className="universe-landing">
    <nav className="landing-nav"><Link className="landing-brand" href="/">WHO SABI<span>NAIJA</span><small>NAIJA PLAY UNIVERSE</small></Link><div><Link href="/install">GET APP</Link><Link href="/feedback">REVIEW</Link><Link href="/login">SIGN IN</Link><Link className="landing-join" href="/signup">JOIN ↗</Link></div></nav>
    <section className="landing-hero"><div className="landing-copy"><p className="universe-kicker"><i/> WHO SABI NAIJA · THE UNIVERSE IS OPEN</p><h1>Your people.<br/><span>Your games.</span><br/>Your legacy.</h1><p>One universe. Different ways to play. Compete with your people, rep your roots and build a name that carries.</p><div className="welcome-ctas"><Link className="universe-primary" href="/signup">CREATE YOUR PLAYER ID <b>↗</b></Link><Link className="universe-secondary" href="/games/who-sabi-naija">PLAY SOLO ARENA</Link></div><div className="landing-proof"><span>01 <small>ONE PLAYER ID</small></span><span>∞ <small>WAYS TO PLAY</small></span><span>NG <small>BUILT FOR THE CULTURE</small></span></div></div><div className="landing-visual"><div className="gta-hero-frame"><img src="/images/lagos-street-hero.jpg" alt="Who Sabi Naija Lagos Street Arena" className="gta-hero-img"/><div className="gta-hero-vignette"/><div className="gta-hud-top"><div className="gta-hud-left"><div className="gta-hud-emblem">WSN</div><div className="gta-hud-stats"><span className="gta-clock">08:05</span><div className="gta-health"><i/></div><span className="gta-cash">₦₦₦₦₦₦₦</span><span className="gta-stars">★★☆</span></div></div><div className="gta-hud-badge"><strong>WHO SABI</strong><span>Naija</span></div></div><div className="gta-street-sign">LEKKI · ARENA 01</div><div className="gta-hud-bottom"><div className="gta-radar"><span>N</span></div><div className="gta-hud-pill">PLAY · COMPETE · CONQUER</div></div></div></div></section>
    <section className="landing-modes"><div className="section-heading"><div><p className="universe-kicker">PICK YOUR MODE</p><h2>Find your arena.</h2></div><p className="section-note">ONE UNIVERSE. MANY EXPERIENCES.</p></div><div className="landing-mode-grid">{modes.map(mode=><Link href={mode.href} key={mode.number} className="landing-mode"><span>{mode.number}</span><small>{mode.status}</small><h3>{mode.title}</h3><p>{mode.detail}</p><b>ENTER ↗</b></Link>)}</div></section>
    <footer className="landing-footer"><span>© 2026 WHO SABI NAIJA</span><div className="footer-links"><Link href="/install">INSTALL PWA / APK</Link><Link href="/feedback">SEND REVIEW &amp; FEEDBACK</Link><Link href="/security">SECURITY &amp; PRIVACY</Link><Link href="/terms">TERMS</Link><span>BUILT FOR THE CULTURE.</span></div></footer>
  </main>;
}
