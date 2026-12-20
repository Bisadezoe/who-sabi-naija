# NAIJA PLAY Build 049 — State Wars & National Rankings

## Added
- State affiliation for all 36 Nigerian states and the Federal Capital Territory.
- Secure state selection through authenticated Supabase RPC; state affiliation is not directly writable through the browser profile update grant.
- National State Wars leaderboard aggregating registered players' lifetime XP, wins and match totals by selected state.
- State squad leaderboard showing up to 100 players in each state, ranked by XP, then wins and matches.
- State Wars page at `/state-wars`, with state selection, national standings, player totals and personal state highlighting.
- Dashboard navigation and featured game-mode card for State Wars.
- Migration `supabase/migrations/011_state_wars.sql`.

## Ranking rules
- States are ranked by combined lifetime player XP; total wins and player count break ties.
- Individual players are ranked by XP, wins and matches.
- Only profiles with a selected state contribute to a state total.
- These are lifetime totals; there is no seasonal reset or reward distribution in this build.
- State affiliation can be changed once every 30 days. Historical XP and matches remain attached to the player account and move with the selected affiliation after an allowed change.

## Apply / deploy
1. Ensure migrations 001–010 are already applied.
2. Run `supabase/migrations/011_state_wars.sql` in Supabase SQL Editor.
3. Deploy this project to Vercel.
4. Sign in and open `/state-wars` to choose a state and view the national standings.

## Validation limits
- ZIP integrity and source-level syntax validation were run for this package.
- No live Supabase migration, live account test, Vercel deployment or production database change was performed.
- Full production Next.js build was not confirmed in this environment.
