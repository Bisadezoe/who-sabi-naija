# NAIJA PLAY — Build 065

## Guilds and Clan Championships

- Added `/naija-quest/guilds` for guild creation, joining, member roster and national guild standings.
- Guilds support a 3–32 character name, unique 2–5 character tag, private 8-character invite code and a maximum of 50 members.
- Added leader/member roles. Guild leaders can disband; regular members can leave. Leaders cannot leave while retaining leadership.
- Guild standings aggregate members' existing `profiles.total_xp`; guild participation does not mint extra XP.
- Added server actions and security-definer RPCs for create, join, leave and disband operations.
- Added migration `025_guilds_clan_championships.sql` and a Quest navigation link.

## Setup

Run migration 025 after migrations 001–024. The new page requires authenticated Supabase access.

## Validation

Changed TypeScript/TSX files were transpiled and the ZIP archive integrity checked. A full Next.js production build, live migration and multi-account guild test have not been performed.
