# NAIJA PLAY Build 060 — Cooperative Boss Battles

## Added
- Cooperative boss arena at `/naija-quest/co-op-battle`.
- Party leader can start one of three regional boss encounters for a party of at least two players.
- Shared boss health, per-player health, party roles, round tracking and turn submissions.
- Four team actions: strike, special, guard and support.
- Server-side turn validation, duplicate-turn prevention and reward distribution.
- XP reward is awarded once to each surviving party member when the team defeats a boss.
- Party page now links directly to the cooperative boss arena.

## Database
- Added `supabase/migrations/020_cooperative_boss_battles.sql`.
- Run after migrations 001–019.
- No live Supabase migration was performed by packaging this build.

## Boss encounters
- The Ijebu Ancient: 420 HP, 12 attack, 240 XP per surviving player.
- Aso Rock Guardian: 600 HP, 16 attack, 360 XP per surviving player.
- The River Titan: 800 HP, 20 attack, 500 XP per surviving player.

## Validation and limitations
- ZIP archive integrity checked.
- Full Next.js production build and live Supabase integration were not run.
- Cooperative battle pages require migration 020 before use.
- Party members must be signed in and in the same party. Only the leader starts an encounter.
