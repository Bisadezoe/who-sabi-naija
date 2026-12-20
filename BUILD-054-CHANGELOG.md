# NAIJA PLAY Build 054 — Naija Quest World Expansion

## Added
- Expanded Naija Quest from 5 to 15 sequential chapters across South West, South East, North West, North East, North Central and South South Nigeria.
- Added ten destinations/story challenges: Ibadan, Ile-Ife, Enugu, Onitsha, Kaduna/Nok heritage, Yankari/Bauchi, Ilorin, Zuma Rock/Niger State, Port Harcourt and Calabar.
- Added ten new collectible relics with rarity tiers and 2,900 additional possible quest XP.
- Expanded the world-map destination legend and regional chapter-art treatments.
- Added Supabase migration `014_naija_quest_world_expansion.sql`; correct answers remain in the server-only answer table and existing RPC enforces sequential unlocks and one-time rewards.

## Existing systems preserved
- Existing five chapters and their progress remain intact.
- Existing quest submission RPC and profile XP integration remain in use.
- No changes to login, multiplayer, tournaments, State Wars or daily rewards.

## Activation
Run migration 014 after migrations 001–013 in Supabase SQL Editor, then deploy the updated project.

## Validation notes
ZIP integrity is checked at packaging. Full Next.js production build and live Supabase migration are not represented as completed unless separately run in the target environment.
