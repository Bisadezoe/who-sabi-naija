# NAIJA PLAY Build 048 — Social Competition Layer

## Added
- Player search by public display name (minimum two characters; capped to 20 results).
- Friend request workflow: send, accept, decline, and pending-state display.
- Persistent player connections stored as canonical UUID pairs.
- Friends list with public player XP and win summaries.
- Head-to-head rivalry records derived from completed multiplayer room results: matches, wins, losses and draws.
- One-click friend rematch room creation through the existing multiplayer room and match engine.
- Incoming rematch invitation inbox with join/decline actions for the invited friend.
- New `/friends` page, dashboard Squad navigation and profile shortcut.
- New migration `supabase/migrations/010_social_competition.sql` with row-level security, restricted table writes, and authenticated RPC functions.

## Security and behaviour
- Friend requests, friendship rows and rematch invitations cannot be inserted or edited directly by browser clients; mutations go through authenticated database functions.
- Request acceptance is restricted to the intended recipient.
- Rematch creation verifies an existing friendship before creating a two-player room and adding both players.
- Player search displays display names and game statistics only; it does not reveal email addresses.
- Rivalry records use completed matches where both connected players have recorded results.

## Apply / deploy
1. In Supabase SQL Editor, run `supabase/migrations/010_social_competition.sql` after migrations 001–009.
2. Deploy this build to Vercel using the existing Supabase environment variables.
3. Sign in with two test accounts, search each display name, send and accept a request, then create a friend rematch.

## Validation limits
- This build package was validated for ZIP integrity and source-level syntax checks where tooling was available.
- No live Supabase migration, account test, Vercel deployment, or production database change has been performed.
