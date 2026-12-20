# NAIJA PLAY Build 070 — Match Integrity & Disputes

## Added
- Match evidence submission by either competing state-team captain using HTTPS evidence links and a short note.
- Result disputes by the opposing captain while a submitted result awaits confirmation.
- Disputed fixture status, reason, reporter, reviewer and review outcome fields.
- Privileged administrator RPC to uphold a reported result or void it and return the fixture to scheduled status.
- National League UI controls for attaching evidence and disputing a result.

## Database
- New migration: `supabase/migrations/030_league_match_integrity.sql`.
- Apply after migrations 001–029.
- Administrator review requires the authenticated JWT `app_metadata.role` claim to equal `admin`. Configure that claim securely server-side; never let a client set it.

## Validation and limitations
- Static TypeScript/TSX transpilation and ZIP integrity checks are performed for this build.
- Full Next.js production build, live migration, two-account test and admin-review test have not been performed.
- Evidence links are stored as URLs; the platform does not download, verify or preserve external evidence files.
- This build adds secure review RPCs, not a dedicated admin review dashboard.
