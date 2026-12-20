# NAIJA PLAY Build 052 — Daily Rewards & Seasonal Championship

## Added
- Secure, once-per-UTC-day check-in rewards with a seven-day streak cycle (5/10/15/20/25/30/50 XP).
- Server-side `claim_naija_daily_checkin()` RPC; duplicate same-day claims are rejected and XP is updated only on the server.
- Season catalog and a 90-day Season 01 seed (`The First Wave`).
- Seasonal XP ledger that records positive changes to trusted profile XP while a season is active.
- Opening seasonal score baseline seeded from existing player XP when migration 012 is applied.
- `/season` page with daily check-in, streak display, player status and national top-100 leaderboard.
- Dashboard navigation link to the Season page.

## Database
- New migration: `supabase/migrations/012_daily_rewards_seasonal_championship.sql`.
- Run after migrations 001–011.
- Season creation, activation, completion and rollover are administrator-managed; no automatic rollover or prize distribution is implemented.
- Daily reset is based on UTC calendar dates.

## Security
- Daily reward claims use an authenticated SECURITY DEFINER RPC.
- Daily claim rows and season ledgers cannot be directly modified by browser clients.
- Seasonal score updates are triggered by trusted profile XP updates.
- Leaderboard is exposed through an authenticated read RPC.

## Validation
- ZIP integrity verified after packaging.
- TypeScript/JSX transpilation checks performed for new page and server action.
- Full Next.js production build and live Supabase migration were not run.
