"use client";
import Link from "next/link";
import { useState } from "react";

const TABS = ["Dashboard", "Leaderboard", "Rooms", "Tournaments", "History", "Profile"] as const;
type Tab = (typeof TABS)[number];

const ME = { name: "DemoPlayer", email: "demo@naijaplay.app", xp: 1260, games: 18, wins: 9, since: "1 Dec 2026" };
const PLAYERS = [
  { name: "Chidinma_Lagos", games: 64, wins: 41, xp: 8420 },
  { name: "NaijaGenius", games: 58, wins: 35, xp: 7110 },
  { name: "Tunde_Abuja", games: 49, wins: 27, xp: 5560 },
  { name: "AmakaPlays", games: 41, wins: 22, xp: 4380 },
  { name: "KanoKing", games: 37, wins: 18, xp: 3290 },
  { name: "DemoPlayer", games: 18, wins: 9, xp: 1260, you: true },
  { name: "PortHarcourtPro", games: 15, wins: 6, xp: 990 },
];
const ROOMS = [
  { code: "K7M2QP", host: "Chidinma_Lagos", n: 2, max: 4 },
  { code: "ZX93AB", host: "KanoKing", n: 1, max: 2 },
  { code: "LAG420", host: "AmakaPlays", n: 3, max: 6 },
];
const TOURNEYS = [
  { title: "Lagos Naija Quiz Night", desc: "Friendly knockout for culture lovers.", n: 11, max: 16, when: "Sat, 26 Dec · 7:00 PM" },
  { title: "Afrobeats Brain Teasers", desc: "Music trivia, all skill levels.", n: 6, max: 8, when: "Sun, 27 Dec · 5:00 PM" },
  { title: "Jollof Wars Trivia", desc: "Food, culture and bragging rights.", n: 14, max: 32, when: "Fri, 1 Jan · 6:00 PM" },
];
const HISTORY = [
  { game: "who sabi naija", room: "K7M2QP", score: 820, correct: 8, date: "18 Dec 2026" },
  { game: "who sabi naija", room: "LAG420", score: 640, correct: 6, date: "16 Dec 2026" },
  { game: "who sabi naija", room: "ZX93AB", score: 910, correct: 9, date: "12 Dec 2026" },
];

export default function Demo() {
  const [tab, setTab] = useState<Tab>("Dashboard");
  const [msg, setMsg] = useState("");
  const [joined, setJoined] = useState<string[]>([]);
  const demoOnly = () => setMsg("Demo only: this action works in the live version once the database is connected.");
  const level = Math.floor(ME.xp / 500) + 1;
  const progress = ME.xp % 500;

  return <main className="shell dashboard">
    <nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href="/">Exit demo ↗</Link></nav>
    <p className="form-message success" role="status">DEMO MODE · sample data only. Nothing here is saved.</p>
    <div className="quick-links">
      {TABS.map(t => <button key={t} className={t === tab ? "primary-button" : "secondary-button"} onClick={() => { setTab(t); setMsg(""); }}>{t}</button>)}
    </div>
    {msg && <p className="form-message error" role="alert">{msg}</p>}

    {tab === "Dashboard" && <>
      <section className="welcome"><p className="eyebrow">PLAYER DASHBOARD</p><h1>Wetin dey, <span>{ME.name}?</span></h1><p className="muted">Track your progress, challenge other players and climb the community rankings.</p></section>
      <div className="dashboard-grid">
        <article className="panel game-panel"><p className="eyebrow">AVAILABLE NOW · GAME 001</p><h2>WHO SABI NAIJA?</h2><p className="muted">Culture, music, food, football and street intelligence. Ten questions. Fifteen seconds each.</p><Link className="primary-button" href="/games/who-sabi-naija">Play now <span>↗</span></Link><span className="status">SOLO PRACTICE MODE</span></article>
        <article className="panel"><p className="eyebrow">PLAYER PROFILE</p><h2>{ME.name}</h2><p className="muted">{ME.email}</p><p className="muted">XP {ME.xp} · Games {ME.games} · Wins {ME.wins}</p><button className="game-play-link" onClick={() => setTab("Profile")}>View full player profile ↗</button><span className="status">DEMO ACCOUNT</span></article>
      </div>
    </>}

    {tab === "Leaderboard" && <>
      <section className="welcome"><p className="eyebrow">THE HALL OF FAME</p><h1>Top <span>players.</span></h1><p className="muted">The community leaderboard ranks players by XP, then wins.</p></section>
      <section className="panel"><div className="leaderboard-head"><span>RANK / PLAYER</span><span>WINS</span><span>XP</span></div>
        {PLAYERS.map((p, i) => <div className={`leaderboard-row ${p.you ? "you" : ""}`} key={p.name}><div className="leader-player"><b className="rank">{String(i + 1).padStart(2, "0")}</b><span>{p.name}{p.you ? " · YOU" : ""}<small>{p.games} games played</small></span></div><strong>{p.wins}</strong><strong>{p.xp.toLocaleString()}</strong></div>)}
      </section>
    </>}

    {tab === "Rooms" && <>
      <section className="welcome"><p className="eyebrow">MULTIPLAYER ARENA</p><h1>Find your <span>people.</span></h1><p className="muted">Create a private room and invite friends with a six-character code, or join an open room.</p></section>
      <div className="dashboard-grid">
        <article className="panel"><p className="eyebrow">HOST A MATCH</p><h2>Create a room</h2><p className="muted">You become the host. Share the room code with friends.</p><button className="primary-button" onClick={demoOnly}>Create private room ↗</button></article>
        <article className="panel"><p className="eyebrow">JOIN A MATCH</p><h2>Open rooms</h2>
          {ROOMS.map(r => <div className="history-row" key={r.code}><div><strong>Room {r.code}</strong><p className="muted small">Host {r.host} · {r.n + (joined.includes(r.code) ? 1 : 0)}/{r.max} players</p></div>
            <button className="game-play-link" onClick={() => setJoined(j => j.includes(r.code) ? j : [...j, r.code])}>{joined.includes(r.code) ? "Joined ✓" : "Join ↗"}</button></div>)}
        </article>
      </div>
    </>}

    {tab === "Tournaments" && <>
      <section className="welcome"><p className="eyebrow">COMMUNITY COMPETITION</p><h1>Naija <span>tournaments.</span></h1><p className="muted">Free competitions. No entry fees or betting.</p></section>
      <section className="panel">{TOURNEYS.map(t => <article className="history-row" key={t.title}><div><strong>{t.title}</strong><p className="muted small">{t.desc} · {t.when} · {t.n + (joined.includes(t.title) ? 1 : 0)}/{t.max} players</p></div>
        <button className="game-play-link" onClick={() => setJoined(j => j.includes(t.title) ? j : [...j, t.title])}>{joined.includes(t.title) ? "Registered ✓" : "Join ↗"}</button></article>)}
        <button className="secondary-button" onClick={demoOnly}>Host a tournament ↗</button></section>
    </>}

    {tab === "History" && <>
      <section className="welcome"><p className="eyebrow">YOUR COMPETITIVE RECORD</p><h1>Match <span>history.</span></h1><p className="muted">Your latest completed multiplayer matches.</p></section>
      <section className="panel">{HISTORY.map(h => <article className="history-row" key={h.room}><div><strong>{h.game}</strong><p className="muted small">Room {h.room} · {h.correct}/10 correct · {h.date}</p></div><strong>{h.score} pts</strong></article>)}</section>
    </>}

    {tab === "Profile" && <>
      <section className="welcome"><p className="eyebrow">PLAYER IDENTITY</p><h1>{ME.name}<span>.</span></h1><p className="muted">{ME.email}</p></section>
      <section className="panel"><p className="eyebrow">PLAYER LEVEL</p><div className="level-line"><strong>LEVEL {level}</strong><span>{ME.xp.toLocaleString()} XP TOTAL</span></div><div className="progress-track"><span style={{ width: `${progress / 5}%` }} /></div><p className="muted small">{500 - progress} XP to Level {level + 1}</p>
        <div className="profile-stats"><div><strong>{ME.xp.toLocaleString()}</strong><small>Total XP</small></div><div><strong>{ME.games}</strong><small>Games</small></div><div><strong>{ME.wins}</strong><small>Wins</small></div></div><p className="muted small">Member since {ME.since}</p></section>
    </>}
  </main>;
}
