# NAIJA PLAY — Build 073

## Player account enforcement and appeals

- Added `naija_player_enforcements` for administrator-issued temporary suspensions and permanent-ban records, with reasons, start/expiry timestamps, status, and lift metadata.
- Added `naija_player_appeals` with authenticated player submission and pending/accepted/rejected review states.
- Added secure RPCs for player status, appeal submission, admin enforcement issuance, admin appeal decisions, and the admin moderation queue.
- Added `/account-status` for players to inspect an active restriction and submit an appeal.
- Extended `/admin` with restriction issuance and appeal review panels while preserving existing dispute and player-report queues.
- Extended the administrator audit action constraint for enforcement and appeal decisions.

## Security and scope notes

- RPCs validate the trusted JWT `app_metadata.role = admin` claim for administrator operations.
- Players can only submit appeals for their own active enforcement records.
- Accepting an appeal lifts the associated active restriction record; rejecting it leaves the restriction active.
- **This build records and displays enforcement status; it does not yet guarantee platform-wide blocking, terminate existing sessions, or revoke Supabase Auth sessions.** Existing game RPCs/server actions still need enforcement checks before restrictions can be described as fully effective across the platform.

## Database

Apply `supabase/migrations/033_player_enforcement_appeals.sql` after migrations 001–032.

## Validation

Static TypeScript/TSX syntax checks and ZIP integrity checks are performed for this archive. A full Next.js production build and live Supabase migration/account tests are not claimed.
