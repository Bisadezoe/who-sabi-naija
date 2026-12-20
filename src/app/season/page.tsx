import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { claimDailyRewardAction } from "@/app/actions/daily-rewards";

export default async function SeasonPage({searchParams}:{searchParams:Promise<{error?:string;claimed?:string}>}) {
  const params=await searchParams; const supabase=await createClient();
  const {data:{user}}=await supabase.auth.getUser(); if(!user) redirect("/login");
  const {data:season}=await supabase.from("naija_seasons").select("id,season_number,title,starts_at,ends_at,status").eq("status","active").maybeSingle();
  const {data:profile}=await supabase.from("profiles").select("display_name,total_xp").eq("id",user.id).maybeSingle();
  const {data:checkins}=await supabase.from("player_daily_checkins").select("checkin_date,streak_day,xp_awarded").eq("user_id",user.id).order("checkin_date",{ascending:false}).limit(7);
  const today=new Date().toISOString().slice(0,10);
  const claimedToday=(checkins||[]).some(c=>c.checkin_date===today);
  const {data:standings,error:standingError}=season?await supabase.rpc("get_naija_season_leaderboard",{p_season_id:season.id}):{data:[],error:null};
  const myRank=(standings||[]).find((p:{player_id:string})=>p.player_id===user.id);
  const streak=checkins?.[0]?.streak_day||0;
  const rewards=[5,10,15,20,25,30,50];
  return <main className="shell dashboard season-page"><nav className="nav"><Link className="brand" href="/">NAIJA<span>PLAY</span></Link><Link className="text-button" href="/dashboard">← Dashboard</Link></nav>
    <section className="season-hero season-page-hero"><div className="season-copy"><div className="season-live"><i/> LIVE CHAMPIONSHIP</div><p className="universe-kicker">NAIJA PLAY · SEASON {String(season?.season_number||1).padStart(2,"0")}</p><h1>{season?.title||"The First Wave"}<span>.</span></h1><p>Every verified XP point earned during the season moves you up the national championship table.</p><div className="season-date">ENDS {season?new Date(season.ends_at).toLocaleDateString():"SEASON NOT CONFIGURED"}</div></div><div className="champion-art" aria-hidden="true"><div className="champion-rays"/><div className="champion-halo"/><div className="champion-cup"><i/><b/><span>NP</span></div><div className="champion-plinth"><strong>SEASON {season?.season_number||1}</strong><small>CHAMPION SERIES</small></div></div></section>
    {params.error&&<p className="form-message error">{params.error}</p>}{params.claimed&&<p className="form-message success">Daily XP reward claimed successfully.</p>}
    <section className="season-tools-grid"><article className="panel daily-reward-panel"><p className="eyebrow">DAILY CHECK-IN · UTC RESET</p><h2>Show up. Earn XP.</h2><p className="muted">Claim once per UTC calendar day. Consecutive check-ins build a seven-day reward cycle.</p><div className="daily-reward-track">{rewards.map((xp,i)=><div className={`daily-reward-day ${streak>=i+1?"earned":""} ${claimedToday&&streak===i+1?"today":""}`} key={i}><small>DAY {i+1}</small><strong>{xp}</strong><span>XP</span></div>)}</div><form action={claimDailyRewardAction}><button className="primary-button" type="submit" disabled={claimedToday}>{claimedToday?"DAILY REWARD CLAIMED ✓":"CLAIM DAILY REWARD ⚡"}</button></form><p className="fine-print">Current streak: {streak} day{streak===1?"":"s"}. Missing a UTC day resets the streak.</p></article>
    <article className="panel season-player-panel"><p className="eyebrow">YOUR CHAMPIONSHIP STATUS</p><h2>{profile?.display_name||"Player"}</h2><div className="season-stat-grid"><div><strong>{(myRank as {season_xp?:number}|undefined)?.season_xp?.toLocaleString()||"0"}</strong><small>SEASON XP</small></div><div><strong>{myRank?`#${(myRank as {player_rank:number}).player_rank}`:"—"}</strong><small>NATIONAL RANK</small></div><div><strong>{(profile?.total_xp||0).toLocaleString()}</strong><small>CAREER XP</small></div></div><Link className="universe-secondary season-play-link" href="/games/who-sabi-naija">PLAY TO EARN XP ↗</Link></article></section>
    <section className="panel season-standings"><div className="section-heading"><div><p className="universe-kicker">NATIONAL COMPETITION</p><h2>Season leaderboard</h2></div><span className="section-note">TOP 100 PLAYERS</span></div>{standingError?<p className="muted">Season standings are unavailable. Apply migration 012.</p>:!standings?.length?<p className="muted">No seasonal scores yet. Be the first to compete.</p>:<div className="season-table">{standings.map((p:{player_id:string;display_name:string|null;season_xp:number;player_rank:number})=><div className={`season-rank-row ${p.player_id===user.id?"you":""}`} key={p.player_id}><b>#{p.player_rank}</b><span>{p.display_name||"Naija Player"}{p.player_id===user.id&&<small> YOU</small>}</span><strong>{p.season_xp.toLocaleString()} XP</strong></div>)}</div>}</section>
    <p className="fine-print">Daily rewards are once per UTC day. Seasonal XP tracks trusted profile XP changes during an active season. Existing XP is included as the opening baseline when migration 012 runs. Season scheduling and rollover are administrator-managed.</p>
  </main>;
}
