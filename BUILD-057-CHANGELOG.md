# Build 057 — RPG Equipment & Inventory

## Added
- Secure equipment catalog with common, rare and epic item tiers.
- Per-player inventory quantities and weapon/armour/charm equipment slots.
- One-time starter kit claim (Bronze Cutlass, Woven Guard, two Herbal Tonics).
- Server-validated equip RPC; clients cannot directly edit inventory or equipped slots.
- Herbal Tonic battle action restores up to 35 HP and consumes one owned tonic.
- Combat now applies equipped attack bonuses to strikes/specials and defence bonuses to enemy damage.
- New `/naija-quest/inventory` page and links from Quest World and Combat Arena.

## Database
Run `supabase/migrations/017_quest_equipment_inventory.sql` after migrations 001–016. The migration replaces the combat-turn RPC with an equipment-aware version.

## Validation and limitations
- ZIP integrity and source-level syntax checks should be run before release.
- Full Next.js production build and live Supabase migration/testing have not been performed.
- The current starter kit is a one-time grant. Rare/epic drops and crafting are future work; catalog entries do not imply they are already owned.
