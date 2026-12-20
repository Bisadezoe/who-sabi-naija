"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
export async function createLeagueTeamAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const teamName=String(formData.get("teamName")||"").trim();
 const {error}=await db.rpc("create_naija_league_team",{p_team_name:teamName});
 redirect(error?`/national-league?error=${encodeURIComponent(error.message)}`:"/national-league?created=1");
}
export async function joinLeagueTeamAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect("/login");
 const teamId=String(formData.get("teamId")||"");
 const {error}=await db.rpc("join_naija_league_team",{p_team_id:teamId});
 redirect(error?`/national-league?error=${encodeURIComponent(error.message)}`:"/national-league?joined=1");
}
export async function generateLeagueFixturesAction() {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const {error}=await db.rpc('generate_naija_league_fixtures');
 redirect(error?`/national-league?error=${encodeURIComponent(error.message)}`:'/national-league?fixtures=1');
}
export async function submitLeagueResultAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const fixtureId=String(formData.get('fixtureId')||''); const winnerId=String(formData.get('winnerId')||'');
 const {error}=await db.rpc('submit_naija_league_result',{p_fixture_id:fixtureId,p_winner_team_id:winnerId});
 redirect(error?`/national-league?error=${encodeURIComponent(error.message)}`:'/national-league?submitted=1');
}
export async function confirmLeagueResultAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const fixtureId=String(formData.get('fixtureId')||'');
 const {error}=await db.rpc('confirm_naija_league_result',{p_fixture_id:fixtureId});
 redirect(error?`/national-league?error=${encodeURIComponent(error.message)}`:'/national-league?confirmed=1');
}

export async function submitLeagueEvidenceAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const fixtureId=String(formData.get('fixtureId')||''); const evidenceUrl=String(formData.get('evidenceUrl')||'').trim(); const note=String(formData.get('note')||'').trim();
 const {error}=await db.rpc('submit_naija_league_match_evidence',{p_fixture_id:fixtureId,p_evidence_url:evidenceUrl,p_note:note});
 redirect(error?`/national-league?error=${encodeURIComponent(error.message)}`:'/national-league?evidence=1');
}
export async function disputeLeagueResultAction(formData: FormData) {
 const db=await createClient(); const {data:{user}}=await db.auth.getUser(); if(!user) redirect('/login');
 const fixtureId=String(formData.get('fixtureId')||''); const reason=String(formData.get('reason')||'').trim();
 const {error}=await db.rpc('dispute_naija_league_result',{p_fixture_id:fixtureId,p_reason:reason});
 redirect(error?`/national-league?error=${encodeURIComponent(error.message)}`:'/national-league?disputed=1');
}
