import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { submitPlayerReportAction } from "@/app/actions/admin-operations";
type Props={searchParams:Promise<{error?:string;sent?:string}>};
export default async function ReportPlayerPage({searchParams}:Props){
 const params=await searchParams; const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const {data:players}=await db.from("profiles").select("id,display_name").neq("id",user.id).order("display_name").limit(200);
 return <main className="universe-shell quest-page"><div className="universe-main" style={{maxWidth:820,margin:"0 auto",width:"100%"}}>
 <header className="universe-topbar"><div><p className="universe-kicker">NAIJA PLAY · COMMUNITY SAFETY</p><p className="universe-season">PLAYER REPORTING</p></div><Link className="universe-secondary" href="/dashboard">← UNIVERSE</Link></header>
 <section className="quest-hero" style={{minHeight:190}}><div className="quest-hero-copy"><p className="universe-kicker">TRUST · FAIR PLAY · RESPECT</p><h1>Report a <span>player.</span></h1><p>Tell our moderation team what happened. Submit accurate information and include relevant details.</p></div></section>
 {params.error&&<p className="progress-notice error">{params.error}</p>}{params.sent&&<p className="progress-notice success">Your report has been submitted for review.</p>}
 <section className="panel quest-inventory-panel" style={{marginTop:20}}><form action={submitPlayerReportAction} className="quest-form"><label htmlFor="playerId">Player</label><select id="playerId" name="playerId" required defaultValue=""><option value="" disabled>Select player</option>{(players||[]).map((p:any)=><option key={p.id} value={p.id}>{p.display_name}</option>)}</select><label htmlFor="category">Report category</label><select id="category" name="category" required defaultValue="harassment"><option value="harassment">Harassment or abuse</option><option value="cheating">Cheating or unfair play</option><option value="impersonation">Impersonation</option><option value="scam_or_spam">Scam or spam</option><option value="other">Other</option></select><label htmlFor="description">What happened? (20–2,000 characters)</label><textarea id="description" name="description" minLength={20} maxLength={2000} rows={7} required placeholder="Describe the incident, where it happened and any relevant context."/><button className="universe-primary" type="submit">SUBMIT REPORT</button></form><p className="muted" style={{marginTop:14}}>Reports are confidential to the reporting player and authorised administrators. False or abusive reports may themselves be subject to moderation.</p></section>
 </div></main>;
}
