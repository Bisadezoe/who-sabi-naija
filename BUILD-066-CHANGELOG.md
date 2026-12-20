# NAIJA PLAY Build 066 — Guild Missions & Clan Wars

## Added
- Weekly guild XP mission progress, credited automatically from actual increases to `profiles.total_xp` for players who are guild members at the time XP is earned.
- Weekly mission display on `/naija-quest/guilds` (shared target: 1,000 XP).
- Guild leader/officer clan challenges, opponent accept/decline flow, and seven-day active competition window.
- Clan-war score tracking from actual profile XP increases during an active war.
- Guild war history and score display.

## Database
- New migration: `026_guild_missions_clan_wars.sql` (run after migrations 001–025).
- Adds `naija_quest_guild_weekly_progress` and `naija_quest_guild_wars`.
- Adds an XP update trigger on `profiles.total_xp` and secure RPCs for challenge creation and response.
- `finalize_naija_quest_guild_wars()` is provided to mark elapsed wars completed and stale pending challenges expired. It must be invoked by a trusted scheduled job or admin process; no scheduler is configured by this build.

## Validation / limitations
- Changed TypeScript/TSX files passed TypeScript transpilation.
- ZIP integrity and SQL structural checks passed.
- No full Next.js production build, live Supabase migration, scheduler setup, or two-account test was performed.
- Weekly mission progress begins accumulating after migration 026 is applied; it does not backfill XP earned earlier in the week.
- XP credited to a guild is based on actual increases to `profiles.total_xp`; XP earned before joining a guild is not counted.
