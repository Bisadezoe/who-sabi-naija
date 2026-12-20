# Build 056 — Combat & Boss Battle System

## Added
- `/naija-quest/battle` turn-based combat screen.
- Three regional opponents: Creekside Raider, Grove Guardian and Arena Champion.
- Quick strike, energy-costing special attack, recovery and retreat actions.
- Health and energy state persisted per player.
- Server-side battle calculations and chapter-completion gates.
- Victory XP awarded to the player's existing profile.
- Combat Arena entry point added to Naija Quest.
- Migration `016_quest_combat_bosses.sql`.

## Security
- Direct client writes to combat tables are revoked.
- Authenticated players can read only their own battle state.
- Battle start and turn resolution use authenticated SECURITY DEFINER RPCs.
- Enemy stats and rewards are read from server-owned catalog rows.

## Activation
Run migration 016 after migrations 001–015, then deploy the project.

## Validation notes
ZIP integrity and static source checks are performed for this package. A live Supabase migration, account test and full production build are not represented as completed.
