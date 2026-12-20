# NAIJA PLAY — Build 062

## Full Multiplayer RPG: Party Presence & Membership Security

Build 062 extends Build 061 without replacing the existing Next.js/Supabase architecture or gameplay systems.

### Added
- Live party presence on `/naija-quest/party` using Supabase Realtime Presence channels.
- Online/offline indicators for every current party member.
- Presence payload identifies the signed-in member and party role; no new presence table is required.
- Party presence is scoped to a party-specific channel and is removed when the client unsubscribes.
- Migration `022_quest_party_presence_rls.sql` replaces the self-referencing membership/party read policies from migration 019 with the SECURITY DEFINER membership helper, preventing recursive RLS evaluation.
- Migration 022 adds party and party-members tables to `supabase_realtime` when the publication exists.
- Party roadmap now correctly marks cooperative boss battles as available and shared objectives/rewards as planned.

### Apply
Run migrations 001–022 in order in Supabase SQL Editor. Deploy the complete project to Vercel with the existing public Supabase URL and anon key environment variables.

### Validation limits
Source-level TypeScript/JSX transpilation and ZIP integrity are checked for this build. No live Supabase account, multi-user presence session, migration execution, or Vercel deployment was performed here.
