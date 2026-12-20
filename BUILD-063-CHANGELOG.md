# NAIJA PLAY Build 063 — Shared Adventure Missions

## Added
- Party-wide adventure chapter progress stored in `naija_quest_party_missions`.
- New server-side RPC `submit_naija_quest_party_mission` validates party membership, chapter order and correct answers.
- A successful team answer completes the chapter for the active party and awards each eligible current member the chapter XP and collectible.
- Party page now displays the shared chapter campaign, completion status, unlock sequence and answer forms.
- Party mission progress is readable only by members of that party and is added to Supabase Realtime when the publication exists.

## Database
- New migration: `supabase/migrations/023_shared_party_adventure_missions.sql`.
- Run after migrations 001–022.

## Validation limits
- ZIP integrity and source-level TypeScript/JSX transpilation are checked for this build.
- No live Supabase migration, multi-account test, or Vercel deployment has been performed.
- Existing individual quest progress is credited when the party clears a chapter. Members who already completed a chapter individually do not receive duplicate XP.
