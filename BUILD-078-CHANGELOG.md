# NAIJA PLAY Build 078 — Tournament Dispute Resolution & Integrity

## Added
- Championship match evidence links and notes, restricted to match participants and accepted only over HTTPS.
- Structured dispute reasons from the opposing participant; disputed results are held rather than advancing automatically.
- Administrator-only championship dispute queue and resolution RPC.
- Uphold/void decisions recorded in the existing administrator audit log.
- Upholding a valid proposed result completes the match and generates the next bracket round when all matches in the current round are resolved; voiding resets the match for replay.
- Championship Arena UI now displays evidence, dispute status, evidence submission and dispute forms.

## Database
Apply `supabase/migrations/038_championship_integrity.sql` after migrations 001–037.

## Limitations
- Evidence is stored as a user-supplied HTTPS URL; files are not uploaded or scanned by this build.
- Evidence authenticity and game telemetry are not independently verified.
- No automated notifications or automatic prize payments are included.
- Full production build and live Supabase testing have not been performed.
