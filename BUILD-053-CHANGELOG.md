# NAIJA PLAY Build 053 — Naija Quest Adventure Engine

## Added
- New authenticated `/naija-quest` adventure page.
- Five Nigerian-inspired chapters: Lagos Island, Osogbo Sacred Grove, Kano Ancient City, Abuja and Cross River rainforest.
- Four-choice knowledge challenges, sequential chapter unlocks and server-validated answers.
- XP rewards are written to the existing `profiles.total_xp` field by a SECURITY DEFINER RPC; this also feeds existing progression and seasonal XP triggers.
- Collectibles are granted once per completed chapter and shown in the player's relic collection.
- Added Naija Quest to dashboard navigation and converted the dashboard frontier teaser into a launch link.
- Added responsive emerald-themed adventure map, chapter cards, challenge forms and collection panels.

## Database
- New migration: `supabase/migrations/013_naija_quest_adventure.sql`.
- Apply after migrations 001–012.
- Correct answers are stored in a separate table with no client read policy; answer validation and XP award occur in one database function.
- Player progress and collectible tables use row-level security and only expose each player's own records.

## Validation / limitations
- ZIP integrity checked after packaging.
- TypeScript/JSX transpilation checks run on new and changed TSX files.
- No live Supabase migration, account test or Vercel deployment performed.
- Full Next.js production build status is reported separately in the delivery note.
