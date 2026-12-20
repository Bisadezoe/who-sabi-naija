# Build 058 — Crafting & Loot System

- Added secure material inventory and recipe catalogue.
- Added four crafting materials and four recipes: River Charm, Ivory Edge, Royal Mail and Herbal Tonic.
- Added one-time starter material bundle.
- Added server-side crafting RPC with locked resource checks and atomic material consumption.
- Added deterministic material drops on newly completed regional battle victories: chapter 1 yields Iron Shards, chapter 2 Spirit Leaves, chapter 3+ River Stones; every victory also yields Hardwood.
- Added `/naija-quest/crafting` workshop page and navigation link.
- Added migration `018_quest_crafting_loot.sql`.

## Activation
Run migration 018 after migrations 001–017, then deploy. No live database changes were made.

## Validation
ZIP integrity and TypeScript/JSX transpilation checks performed. Full Next.js production build and live Supabase tests were not performed.
