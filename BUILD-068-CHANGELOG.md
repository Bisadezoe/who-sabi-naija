# NAIJA PLAY Build 068 — National Esports League

## Added
- `/national-league` state-team competition page.
- One team per Nigerian state/FCT, with a captain and members.
- Team creation based on the player's existing `profiles.state_name` affiliation.
- State-matched team joining and one-team-per-player enforcement.
- League standings aggregate current member lifetime XP and wins.
- Team roster display and dashboard/rail navigation.

## Database
- Migration `028_national_esports_league.sql`.
- Tables: `naija_league_teams`, `naija_league_members`.
- RPCs: `create_naija_league_team`, `join_naija_league_team`, `get_naija_league_standings`.
- Direct table writes revoked from authenticated clients; writes occur through security-definer RPCs.

## Limitations
This is the initial state-team and standings foundation. It does not yet include scheduled fixtures, seasonal XP resets, qualification matches, automatic match verification, prize pools or prize payouts. Standings use lifetime XP and wins of current team members.

## Validation
Archive integrity checked. TypeScript/TSX syntax transpilation and SQL static checks performed. Full Next.js production build, live migration and multi-account Supabase testing were not performed.

## Deployment
Run migration 028 after migrations 001–027 in Supabase SQL Editor, then deploy the project to Vercel.
