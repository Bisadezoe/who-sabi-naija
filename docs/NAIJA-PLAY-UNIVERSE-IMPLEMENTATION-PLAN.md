# NAIJA PLAY — Universe Transformation Blueprint

## Product decisions
- **Identity:** Nigerian gaming and entertainment universe.
- **Visual direction:** premium esports; near-black surfaces, violet and electric-blue accents, restrained glow, high contrast and responsive layouts.
- **First delivery:** hybrid foundation combining a unified lobby, solo arena, multiplayer battles, progression and missions.
- **Existing foundation:** Next.js 15 / React 19 / Supabase; preserve existing auth, profiles, quiz bank, rooms, tournaments, leaderboard and history.

## Product pillars
1. **One player identity:** a persistent profile, XP, level, stats, match history and achievements.
2. **Multiple game modes:** WHO SABI NAIJA? solo arena first; 1v1 rooms and tournaments reuse existing multiplayer systems.
3. **Competition:** friend challenges, rematches, ranked seasons, state and community leaderboards.
4. **Progression:** XP, levels, titles, badges, career objectives and seasonal rewards.
5. **Discovery:** Naija Quest, Party Mode and collectible cultural content as later expansions.

## Navigation / information architecture
- `/dashboard` — Universe lobby and player home.
- `/games/who-sabi-naija` — solo knowledge arena.
- `/rooms` and `/rooms/[code]` — multiplayer matchmaking / private room play.
- `/tournaments` — organised competitive events.
- `/leaderboard` — global ranking.
- `/history` — match history.
- `/profile` — player identity and progression.
- `/missions` — career objectives and mission board.
- Future: `/quest`, `/party`, `/states`, `/collection`, `/seasons`.

## Delivery phases
### Phase 1 — Universe foundation (current Build 046)
- Replace the plain dashboard with a premium esports lobby.
- Surface player XP, level, match and win stats.
- Bring Solo Arena, Battle Arena, Tournaments and Leaderboard into one mode selector.
- Add mission-board preview and a dedicated mission page using existing profile stats.
- Clearly label future content and reward previews; do not imply unimplemented rewards are claimable.

### Phase 2 — Validated progression services
- Add achievement and mission tables with per-user RLS.
- Use server-side, idempotent award functions; never trust client-submitted XP.
- Record match events once, award XP once, and reconcile profile totals from authoritative match results.
- Add achievement unlock notifications and profile showcase.

### Phase 3 — 1v1 competitive layer
- Invite link / friend challenge flow, rematch, match result screen and rivalry history.
- Reuse room and authoritative match engine already in the repository.
- Add matchmaking queue only after concurrency and abuse protections are tested.

### Phase 4 — Daily and seasonal content
- Rotating missions, season XP, weekly challenges and state-based team scoring.
- Time-zone-aware reset rules; Nigeria default timezone `Africa/Lagos`.
- Fair play: no pay-to-win stats, no punitive streak loss, no misleading scarcity.

### Phase 5 — Naija Quest and Party Mode
- Chapter-based Nigeria-inspired exploration with original characters and licensed / original content only.
- Party mode with private rooms and social play.
- Build these after retention and multiplayer telemetry show demand.

## Core data model additions (planned)
- `player_achievements(user_id, achievement_key, unlocked_at)` unique on user + key.
- `player_mission_progress(user_id, mission_key, period_key, progress, completed_at, claimed_at)` unique on user + mission + period.
- `player_seasons(user_id, season_id, season_xp, tier)` unique on user + season.
- `match_events(match_id, user_id, event_key, created_at)` unique event key to prevent duplicate awards.
- Server-only award RPC validates match completion and mission criteria, then updates XP and unlocks in one transaction.

## Non-functional requirements
- Mobile-first; test Android tablet and small phones as well as desktop.
- Keep the app usable on variable Nigerian mobile networks; compress art and avoid autoplay video.
- Server-side authorization and Supabase RLS for all player-owned data.
- Never expose Supabase service-role credentials in client code.
- Analytics: onboarding completion, game start/completion, match completion, return sessions, mode adoption and errors.
- Accessibility: keyboard support, visible focus, reduced-motion support, sufficient contrast and screen-reader labels.

## Acceptance criteria for Phase 1
- Authenticated users land on the Universe lobby.
- Lobby uses existing profile data and does not invent player stats.
- All live links resolve to existing routes.
- Mission progress reflects profile match/win counts; reward values are visibly marked as previews until server-side award logic exists.
- Layout works at 360px mobile width, tablet and desktop.
- No database migration or production deployment is required for this UI phase.

## Build 047 delivery — progression foundation
- Migration 009 introduces the achievement catalog, per-player achievements, one-time career mission claims and the secure claim RPC.
- Achievement unlocks are database-triggered from authoritative profile counters.
- Mission claims validate profile match/win totals, award fixed XP server-side and reject duplicate claims.
- Authenticated profile updates are restricted to display name, avatar URL and bio; competitive totals are no longer directly client-editable.
- `/missions` now offers claimable career objectives and an achievement collection; `/profile` displays the trophy case.
- Current mission counters use completed multiplayer matches only. Solo practice tracking and recurring daily/weekly missions remain later work.


## Build 048 — Social Competition Layer
- Added display-name player search, friend requests and accepted player connections.
- Added authenticated server-side RPCs for friend request lifecycle, rematch invitation inbox and friend rematch room creation.
- Added head-to-head rivalry summaries based on completed multiplayer match results.
- Added `/friends` social hub and dashboard/profile entry points.
- Database migration: `010_social_competition.sql` (run after 001–009).
- Next: notifications for incoming requests/invites, rematch acceptance UX, and team/clan foundations.

## Build 049 — State Wars
- Added player state affiliation across Nigeria's 36 states and FCT.
- Added authenticated state assignment RPC and national aggregate rankings.
- Added state-specific player rankings and `/state-wars` interface.
- Current scoring is lifetime aggregated XP with wins and player count as tie-breakers. Seasonal scoring, state-versus-state match fixtures, prizes and resets remain future work.


## Build 050 — Visual direction update
The dashboard now uses an emerald-and-black championship campaign aesthetic inspired by the supplied reference, with a trophy hero and XP-level milestone track. Existing game routes and Supabase progression remain intact. No daily check-in reward system was introduced.

## Build 052 — Daily Rewards & Seasonal Championship
- Added secure daily UTC check-ins with a seven-day XP reward cycle.
- Added active season metadata, seasonal XP ledger and national leaderboard.
- Added `/season` championship page and dashboard entry point.
- Season lifecycle and rollover remain administrator-managed; automatic prize distribution is not implemented.

## Build 053 — Naija Quest Adventure Engine
- Added five sequential, server-validated Nigerian cultural/location chapters.
- Added player chapter progress and collectible relic inventory.
- Chapter completion awards XP through the existing trusted profile progression path.
- Route: `/naija-quest`; database migration: `013_naija_quest_adventure.sql`.

## Build 055 — Character & Story Engine
- Added persistent player character selection (Ade, Zainab, Tunde).
- Added chapter-gated NPC encounters with branching choices and one-time item rewards.
- Encounter decisions and rewards are stored server-side; existing chapter XP progression remains unchanged.
- Migration 015 is required after migrations 001–014.

## Build 056 — Quest Combat
Introduces server-authoritative turn-based encounters, player health/energy, strike/special/recovery/retreat actions, three chapter-gated regional opponents, and victory XP. Activate with migration 016 after migrations 001–015.

## Build 059 — Cooperative Naija Quest party foundation
- Private party creation and join codes (2–4 players).
- Secure roster visibility, membership uniqueness and leader succession.
- Next cooperative increments: shared objectives, synchronized boss battles, party rewards and trading.
