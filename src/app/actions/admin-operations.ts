"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
export async function reviewLeagueDisputeAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const fixtureId=String(formData.get("fixtureId")||""); const outcome=String(formData.get("outcome")||"");
 if(!fixtureId || !["upheld","voided"].includes(outcome)) redirect("/admin?error=Invalid+review+request");
 const {error}=await db.rpc("admin_review_naija_league_dispute",{p_fixture_id:fixtureId,p_outcome:outcome});
 redirect(error?`/admin?error=${encodeURIComponent(error.message)}`:"/admin?reviewed=1");
}
export async function reviewPlayerReportAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const reportId=String(formData.get("reportId")||""); const outcome=String(formData.get("outcome")||""); const note=String(formData.get("adminNote")||"");
 if(!reportId || !["reviewed","dismissed"].includes(outcome)) redirect("/admin?error=Invalid+report+review");
 const {error}=await db.rpc("admin_resolve_naija_player_report",{p_report_id:reportId,p_outcome:outcome,p_admin_note:note});
 redirect(error?`/admin?error=${encodeURIComponent(error.message)}`:"/admin?reportReviewed=1");
}
export async function submitPlayerReportAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const player=String(formData.get("playerId")||""); const category=String(formData.get("category")||""); const description=String(formData.get("description")||"");
 const {error}=await db.rpc("submit_naija_player_report",{p_reported_player_id:player,p_category:category,p_description:description});
 redirect(error?`/report-player?error=${encodeURIComponent(error.message)}`:"/report-player?sent=1");
}
export async function issuePlayerEnforcementAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const player=String(formData.get('playerId')||''); const action=String(formData.get('action')||''); const reason=String(formData.get('reason')||''); const duration=action==='temporary_suspension'?Number(formData.get('durationHours')):null;
 const {error}=await db.rpc('admin_issue_naija_enforcement',{p_player_id:player,p_action:action,p_reason:reason,p_duration_hours:duration});
 redirect(error?`/admin?error=${encodeURIComponent(error.message)}`:'/admin?enforcementIssued=1');
}
export async function reviewPlayerAppealAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const appeal=String(formData.get('appealId')||''); const outcome=String(formData.get('outcome')||''); const note=String(formData.get('adminNote')||'');
 const {error}=await db.rpc('admin_review_naija_player_appeal',{p_appeal_id:appeal,p_outcome:outcome,p_admin_note:note});
 redirect(error?`/admin?error=${encodeURIComponent(error.message)}`:'/admin?appealReviewed=1');
}
export async function submitPlayerAppealAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const enforcement=String(formData.get('enforcementId')||''); const message=String(formData.get('message')||'');
 const {error}=await db.rpc('submit_naija_player_appeal',{p_enforcement_id:enforcement,p_message:message});
 redirect(error?`/account-status?error=${encodeURIComponent(error.message)}`:'/account-status?appealSent=1');
}
export async function reviewChampionshipDisputeAction(formData:FormData){const db=await createClient();const {data:{user}}=await db.auth.getUser();if(!user)redirect('/login');const match=String(formData.get('matchId')||'');const outcome=String(formData.get('outcome')||'');const note=String(formData.get('adminNote')||'');if(!match||!['upheld','voided'].includes(outcome))redirect('/admin?error=Invalid+championship+review');const {error}=await db.rpc('admin_review_naija_championship_dispute',{p_match_id:match,p_outcome:outcome,p_note:note});redirect(error?`/admin?error=${encodeURIComponent(error.message)}`:'/admin?championshipReviewed=1');}
