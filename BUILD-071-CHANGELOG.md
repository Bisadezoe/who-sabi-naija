# NAIJA PLAY — Build 071

## Admin & Operations Centre

- Added `/admin`, restricted at the server-rendered page boundary to authenticated users whose trusted JWT `app_metadata.role` is `admin`.
- Added `get_naija_admin_overview()` security-definer RPC with server-side role validation and aggregate counts for league teams, members, fixtures, pending confirmations, completed fixtures and disputes.
- Added a dispute review queue showing competing teams, dispute reason, proposed winner, notes and evidence URL.
- Added secure review action: uphold a disputed result or void it and return the fixture to scheduled status.
- Added `naija_admin_audit_log` and immutable-by-client audit inserts from the review RPC; administrators can read the audit log.
- Added migration `031_admin_operations_centre.sql` after migrations 001–030.

## Security notes

- Role must be assigned through trusted Supabase Auth `app_metadata`, never `user_metadata` or client input.
- RPCs validate the admin claim independently of the page check.
- No service-role key is used in browser code.
- Evidence links are displayed as externally hosted links; content is not fetched or verified by the platform.

## Validation and limitations

- ZIP archive integrity checked.
- TypeScript/TSX transpilation checked for new page and server action.
- SQL static checks performed; migration not applied to a live Supabase project.
- Full Next.js production build and live admin-account test not performed.
- This initial operations centre covers league oversight and dispute review. General player suspension, guild moderation, tournament controls and a full analytics dashboard remain future work.
