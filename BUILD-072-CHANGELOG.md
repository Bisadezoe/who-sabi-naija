# NAIJA PLAY Build 072 — Player Reports & Moderation Queue

## Added
- Player-facing `/report-player` submission page.
- Secure `submit_naija_player_report` RPC with category validation, description length checks, self-report prevention, target-account validation and a five-report-per-24-hour limit.
- Admin-only report queue in `/admin`, including reporter, reported player, category and incident description.
- Secure admin resolution RPC to mark reports reviewed or dismissed, with optional moderator note.
- Audit log entries for report decisions.
- Admin overview now includes open-report count and report details.

## Migration
- `supabase/migrations/032_player_reports_moderation.sql`
- Apply after migrations 001–031.

## Limitations
- Report review does not itself suspend or ban accounts. Enforcement requires a separate trusted moderation action and integration with account access checks.
- Report evidence uploads are not included; reports are text-based.
- Admin role remains trusted JWT `app_metadata.role=admin`.

## Validation
- Static TypeScript/TSX transpilation and SQL structural checks performed where available.
- No live Supabase migration, account test or full Next.js production build is claimed.
