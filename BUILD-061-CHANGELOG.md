# NAIJA PLAY Build 061 — Real-Time Party Communication

## Added
- Supabase Realtime subscriptions on cooperative battle, member, turn and party chat changes.
- Live raid page refreshes when battle state changes, without manual page refresh.
- Party chat panel on `/naija-quest/co-op-battle` with recent messages and sender labels.
- Database-backed `send_naija_quest_party_message` RPC with membership validation, 1–500 character limit and a two-second per-player cooldown.
- RLS read access limited to current adventure party members; direct table writes remain revoked.
- Migration 021 adds party chat and registers relevant tables in `supabase_realtime` when that publication exists.

## Migration
Run `supabase/migrations/021_quest_realtime_party_chat.sql` after migrations 001–020, then deploy the project. Realtime delivery requires Supabase Realtime to be enabled for the project. The migration adds the tables to `supabase_realtime` if the publication exists.

## Validation and limitations
- ZIP archive integrity verified.
- Source-level TypeScript/JSX transpilation checks performed for changed TSX files.
- Full `next build`, live Supabase migration, multi-account realtime test and production deployment were not performed.
- Realtime refreshes the existing turn-based cooperative battle; this build does not introduce simultaneous movement or voice/video chat.
