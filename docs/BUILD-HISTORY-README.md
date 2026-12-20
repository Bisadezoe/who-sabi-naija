# NAIJA PLAY — Build 006

A mobile-responsive Nigerian gaming platform foundation built with Next.js 15, React 19, TypeScript and Supabase Auth.

## Implemented
- Email/password registration and sign-in, email confirmation, password recovery and protected player dashboard.
- Supabase-backed player profile display with XP, games played and wins read from the protected `profiles` table.
- **Playable first game: WHO SABI NAIJA?** Ten questions across Nigerian language, music, food, geography, culture, football and history; 15-second question timer; answer feedback; final score; replay.
- Responsive dark gaming interface designed for desktop, tablet and mobile.
- ESLint script uses ESLint 9 (`npm run lint`).

## Important current limitations
- The quiz is currently a solo practice game. Scores are held in the browser session and are **not** submitted to Supabase or a public leaderboard. This is deliberate: score updates must be validated by trusted server-side logic so players cannot forge XP or wins.
- Multiplayer rooms, matchmaking, chat, tournaments, payments, moderation and production leaderboards are not implemented yet.
- The app is not live-connected until Supabase credentials are configured. Authentication and profile features therefore require the setup below.
- A production deployment has not been verified from this archive. Dependency installation/build checks could not be completed in this environment.

## Run locally
```bash
npm ci
cp .env.example .env.local
# Fill in NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_ANON_KEY
npm run dev
```

## Supabase setup
1. Create a Supabase project.
2. Run `supabase/migrations/001_profiles.sql`, then `002_auth_hardening.sql` in the Supabase SQL Editor.
3. Copy the project URL and publishable/anon key into `.env.local`.
4. In Authentication → URL Configuration, set the Site URL and add local and production redirect URLs.
5. Keep email confirmation enabled for production and configure custom SMTP before public launch.
6. Test registration, confirmation, sign-in, dashboard, sign-out and password recovery.

## Suggested next build stages
1. Authoritative server-side game session and score submission (never trust client-submitted XP or wins).
2. Public player profiles and leaderboard backed by validated game results.
3. Multiplayer room creation, invite codes, matchmaking and real-time game state.
4. More Nigerian games, tournaments, reporting/moderation and admin tools.
5. Production hardening: rate limits, CAPTCHA, privacy/terms pages, monitoring, backups and load/security testing.

## Security notes
Only the publishable/anon key belongs in `NEXT_PUBLIC_SUPABASE_ANON_KEY`. Never expose the Supabase `service_role` key or database password in browser code, GitHub or chat. Configure CAPTCHA/rate limiting and review the database policies before opening registration to the public.


## Build 008 — Live multiplayer lobby

New migration: `supabase/migrations/004_live_match_lobby.sql`. Run after migrations 001–003. The room page subscribes to Supabase Realtime for room and membership changes, supports player ready/cancel-ready, and lets the host start only when at least two players are present and all non-host players are ready.

Enable `game_rooms` and `game_room_players` in the Supabase Realtime publication if the migration cannot add them automatically. The room status changes to `playing`; synchronized question delivery, authoritative answer validation, and scoring are not yet implemented.

## Build 009 — Authoritative multiplayer quiz

New migration: `supabase/migrations/005_authoritative_match_engine.sql`.
Run after migrations 001–004. It seeds ten WHO SABI NAIJA questions, creates
answer/result tables, and adds server-side RPCs for match state, answer submission,
and host-controlled question progression. Correct answers are not returned in the
question payload; the database calculates correctness and awards 100 points.

Open `/rooms/[code]/play` after the host starts a match. The host advances the round
when its server deadline expires; other players see the same question and server
deadline. Final results are written to `game_match_results`.

This is the first authoritative playable multiplayer quiz milestone, not a full
production tournament system. Realtime publication permissions, concurrent match
testing, leaderboard aggregation, and end-to-end testing against a live Supabase
project remain launch checks.

At match completion, the database awards match XP to `profiles.total_xp`, increments `games_played`, and increments `wins` for the top score (ties count as wins). These changes occur inside the trusted database function, not from client-supplied scores.

## Build 010 — player progression and tournaments

Build 010 extends Build 009 without replacing the existing authentication, lobby, or match engine.

### New player areas
- `/profile` — player XP, games, wins, and a simple level display (500 XP per level).
- `/history` — latest completed multiplayer match results for the signed-in player.
- `/tournaments` — create a free WHO SABI NAIJA? tournament, view upcoming tournaments, and register/cancel while registration is open.
- Dashboard shortcuts to profile, history, tournaments and leaderboard.
- Leaderboard explanatory copy now reflects server-side match scoring.

### Database update
Run `supabase/migrations/006_progression_tournaments.sql` in the Supabase SQL Editor **after** migrations 001–005. It creates tournament and registration tables, read-only authenticated policies, and security-definer RPCs for creating, joining and cancelling tournaments. Tournament registration is free; no payments, betting or prize distribution are implemented.

### Run locally
1. Extract this ZIP.
2. Copy `.env.example` to `.env.local` and fill in the Supabase URL and anon key.
3. Run `npm install` and then `npm run dev`.
4. Open `http://localhost:3000`.

### Current scope / limitations
Tournament creation and registration are implemented, but automated brackets, tournament match scheduling, tournament standings, notifications and prize distribution are not. Match history includes completed multiplayer matches only; solo practice is not persisted. Level display is a simple XP-derived progression indicator, not yet a reward/achievement engine.

This archive has been checked for ZIP integrity. It has not been connected to the user's Supabase project or verified with a live multiplayer session; apply migrations and test in a staging Supabase project before public launch.


## Build 011 — Central Nigerian trivia question bank

This build adds a database-backed question bank for WHO SABI NAIJA? while retaining the local TypeScript bank as a fallback.

### Included
- New migration: `supabase/migrations/007_nigerian_question_bank.sql`.
- Imports the existing 345 local questions and adds 49 supplemental Nigerian questions (394 seeded records total, with prompt-level duplicate protection).
- Categories include music, food, culture, language, entertainment, sports, history, geography, business and everyday Nigerian life.
- Question metadata supports source label, source URL, licence, review status, region and language.
- `get_solo_quiz_questions()` returns a random batch and shuffles answer choices in the database.
- `GET /api/questions` serves questions from Supabase and returns the available published-question count.
- WHO SABI NAIJA? now loads from the central database first, supports category selection, and falls back to the local bank if Supabase is unavailable.

### Apply the database update
1. Open your Supabase project → SQL Editor.
2. Run migrations 001–006 first if they have not already been applied.
3. Run `supabase/migrations/007_nigerian_question_bank.sql`.
4. Deploy this project with `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` configured.
5. Open `/games/who-sabi-naija` and start a round. The question header should show `DATABASE` when the central bank is being used.

### Important content and scale notes
- This is the first integrated seed pack, not a million-question import. It contains 394 seed records; future batches should be added through reviewed imports.
- The seeded content is labelled `original-curated`. No third-party site's entire question bank has been copied.
- The `review_status` field supports draft, needs_review, published and rejected. The current seed is published so the game works immediately; review facts and sources before a large public launch.
- To inspect the current database size, run:
  `select category, count(*) from public.naija_question_bank where review_status='published' group by category order by category;`
- To add questions, insert rows into `public.naija_question_bank`; use a source URL and accurate licence value for externally sourced content. Keep four distinct options and ensure `correct_answer` is one of them.

### Build 011 validation
The archive was structurally updated. A live Supabase migration, production deployment, and end-to-end browser test have not been performed in this environment.


## Build 012 — Scalable question ingestion and quality controls

Build 012 adds a safe bulk-import workflow for expanding the Nigerian trivia bank in reviewed batches.

### New files
- `supabase/migrations/008_question_quality_metadata.sql` adds difficulty, tags, import-batch and verification metadata.
- `scripts/import-question-bank.mjs` validates JSONL question packs, checks required fields and answer integrity, skips prompts already in the database, and inserts in batches of 250.
- `data/question-bank-template.jsonl` is the import format example.

### Database setup
After migration 007, run `supabase/migrations/008_question_quality_metadata.sql` in the Supabase SQL Editor.

### Import workflow (Windows PowerShell)
1. Install project dependencies with `npm install`.
2. Create a local `.env.local` or set shell variables. For the importer, set `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` in your local terminal only.
3. Keep the service-role key private. Never add it to `NEXT_PUBLIC_*`, browser code, GitHub, screenshots, or chat.
4. Prepare a UTF-8 JSONL file with one question object per line.
5. Validate first: `node scripts/import-question-bank.mjs data/my-pack.jsonl --dry-run`
6. Import: `node scripts/import-question-bank.mjs data/my-pack.jsonl`
7. Set each approved question's `review_status` to `published`; new imported questions default to `needs_review` unless explicitly overridden.

### Content quality rules
- Four distinct options; exactly one correct answer.
- The `correct_answer` must exactly match one option.
- Every question needs a concise explanation.
- Original questions use `licence: "original-curated"`.
- External questions must include a source URL and a permitted licence label.
- Avoid copying proprietary quiz banks or reproducing copyrighted question sets.
- Review volatile facts (office holders, rankings, current prices, active rosters) with an `verified_at` date before publishing.
- Use `difficulty` values beginner, intermediate, advanced or expert.

### Scale strategy
Do not load one million unreviewed questions in a single batch. Grow by small, traceable imports (for example 250–500 questions per batch), review each batch, then publish. This keeps provenance, duplicates and factual errors manageable.

### Build 012 validation status
The bulk-import script and SQL migration are included in the archive. They have not been run against the user's live Supabase project. Migration 008 must be applied after migration 007.


## Question bank expansion — Batch 001

The first expansion batch is `data/question-bank-batch-001.jsonl` and contains 50 newly drafted questions. Together with the original 394-question seed, the packaged content now contains 444 question records (394 existing + 50 expansion drafts). The 50 new records are deliberately marked `needs_review`; they are not automatically published to live solo games. Review facts, answer keys, explanations and source links before changing their status to `published`.

Validate the batch before import:

```bash
node scripts/import-question-bank.mjs data/question-bank-batch-001.jsonl --dry-run
```

Import after applying migrations 007 and 008 and configuring the local Supabase environment variables:

```bash
node scripts/import-question-bank.mjs data/question-bank-batch-001.jsonl
```

Do not put the Supabase service-role key in client-side environment variables, source control, or screenshots.


## Question expansion — Batch 002

- Added 50 original question drafts in `data/question-bank-batch-002.jsonl`.
- All entries are marked `needs_review`; they are not automatically published.
- Review factual accuracy, improve citations, and remove any disputed wording before import.
- Validate/import with the question-bank script after configuring the Supabase environment variables.


## Question bank expansion — Build 015

Batch 003 adds 82 original Nigerian trivia question drafts in `data/question-bank-batch-003.jsonl`. All are marked `needs_review`; verify each answer and add reliable source records before publication. The packaged cumulative planning count is 576 (394 existing + 50 + 50 + 82). This is not a live Supabase count. See `data/question-bank-expansion-ledger.md`.


### Question bank expansion — Batch 004

Batch 004 adds 100 original-curated Nigerian questions in `data/question-bank-batch-004.jsonl`. Entries include four options, correct answer, explanation, source URL, and `needs_review` status. Review every item before publishing.

### Question bank expansion — Batch 005

The `data/question-bank-batch-005.jsonl` file adds 100 original-curated Nigerian trivia drafts across food and drinks, music, Nollywood, sports, technology and public institutions, geography, language and literature, culture, and history. All are marked `needs_review`. The expansion ledger records 769 packaged questions (394 baseline + 375 expansion drafts); this is not a live Supabase count. Verify each fact and source before publishing. Import using the existing `questions:import` workflow after the required migrations have been applied.


## Question bank expansion — Batch 006

Batch 006 adds 105 original-curated Nigerian trivia draft questions in `data/question-bank-batch-006.jsonl`. They are marked `needs_review` and must be fact-checked before publication.


## Question bank expansion — Batch 008

Batch 008 adds 50 original-curated Nigerian trivia drafts in geography, history, culture, food, music, film, sports, science and civics. All are marked `needs_review`; source URLs are suggested references and must be checked against the exact claim before publication. Packaged cumulative count: 1,050 (394 baseline + 656 expansion drafts). This is not a live Supabase count.


## Question bank expansion — Batch 010

Batch 010 adds 100 original-curated Nigerian trivia drafts across geography, history, civics, culture, food, literature, music, sports and science. All are marked `needs_review`; source URLs are suggested references and must be checked against each exact claim before publication. Packaged cumulative count: 1,238 (394 baseline plus expansion drafts). This is not a live Supabase count.


## Question bank expansion — Batch 011

Adds 100 original-curated Nigerian trivia drafts in `data/question-bank-batch-011.jsonl`. All new records remain `needs_review`; source URLs are suggested verification starting points, not proof of fact-checking. Packaged cumulative count: 1,338 (394 baseline + 944 expansion drafts).


## Question bank expansion — Batch 012

Batch 012 adds 50 original-curated Nigerian trivia drafts across geography, history, culture, food, literature, music, sports and public institutions. They are stored in `data/question-bank-batch-012.jsonl` and remain `needs_review`; source links are starting points and must be checked against each specific claim before publication.


## Question bank expansion — Batch 013

Batch 013 adds 127 original-curated Nigerian trivia drafts, bringing the packaged project total to 1,500 (394 baseline + 1,106 expansion drafts). All Batch 013 records are marked `needs_review`; source links and factual answers require editorial verification before publication. This is a package count, not a live Supabase count.


## Question bank expansion — Batch 014

Batch 014 adds 47 original-curated draft questions across geography, history, culture, food, music, entertainment, sports, science, business and languages. All are marked `needs_review`; source verification is required before publication. Run `npm run questions:validate -- data/question-bank-batch-014.jsonl` or the importer dry-run before importing.


### Question bank expansion — Batch 017

Batch 017 adds 100 original-curated Nigerian trivia drafts in `data/question-bank-batch-017.jsonl`. All records are `needs_review` and must be fact-checked before publishing.


## Question bank expansion — Build 030

Batch 018 adds 150 original draft questions in `data/question-bank-batch-018.jsonl`. All are marked `needs_review`; the source URL field is blank until an editor verifies each claim against an authoritative source. See `data/question-bank-counts-build-030.md` for reconciled prompt counts. Run the existing validation/import scripts only after editorial review.


## Question bank — Build 031

The packaged content currently contains **1,838 distinct question prompts** by exact-normalized comparison across the local solo-game bank and JSONL import batches. This is a draft inventory, not a count of fact-checked or live database questions. See `data/question-bank-counts-build-031.md` for the calculation and `data/question-bank-expansion-ledger.md` for batch history. Batch 019 contributes 45 new unique drafts; all are `needs_review` and have no source URLs until editorial verification.


## Question bank — Build 032

The packaged content contains **1904 distinct question prompts** by exact-normalized comparison across the local solo-game bank and JSONL import batches. This is a draft inventory, not a count of fact-checked or live database questions. Batch 020 adds 27 new unique question drafts. See `data/question-bank-counts-build-032.md` and `data/question-bank-expansion-ledger.md`. All Batch 020 entries are `needs_review`; source URLs are blank pending editorial verification.


## Build 034 question-bank expansion
Batch 022 adds 50 source-linked Nigerian trivia drafts. See `data/question-bank-batch-022.jsonl` and `data/question-bank-counts-build-034.md`. All remain `needs_review`; do not publish until editorial verification.


### Question bank expansion — Build 035
Batch 023 adds 51 source-linked Nigerian trivia drafts in `data/question-bank-batch-023.jsonl`. They are marked `needs_review` and are not automatically published. Review source claims and semantic duplicates before importing. See `data/question-bank-counts-build-035.md` for the reconciled packaged count.


## Question bank — Build 036
- Packaged distinct draft prompts: 2142 (reconciled Build 035 baseline plus 41 net-new Batch 024 prompts).
- Batch 024 is source-linked and marked `needs_review`; it is not yet approved for publication.
- No live Supabase import or deployment was performed.


## Question-bank expansion — Build 037
Batch 025 adds 41 source-linked Nigerian culture, heritage, institutions and census-history question drafts. See `data/question-bank-batch-025.jsonl` and `data/question-bank-counts-build-037.md`. Records remain marked `needs_review`; this package does not indicate a live Supabase import.


Question-bank expansion — Build 038: Batch 026 adds 37 source-linked Nigerian geography and civics question drafts. All remain `needs_review`; no live database import was performed. See `data/question-bank-counts-build-038.md`.


## Build 039 — question-bank expansion
- Added Batch 027 with 117 source-linked Nigerian trivia question drafts.
- Every expansion set from this build onward is planned to contain at least 100 new questions.
- All additions are marked `needs_review`; no live Supabase import or deployment was performed.


Question bank Build 040 adds 103 source-linked draft questions in `data/question-bank-batch-028.jsonl`. All are marked `needs_review`; see `data/question-bank-counts-build-040.md`.


## Question bank update — Build 041
Batch 029 adds 116 source-linked Nigerian trivia drafts. All new records are marked `needs_review`; editorial and semantic-duplicate review is required before publication. The packaged draft count is 2556; this is not a live Supabase count.


### Question bank update — Build 042
Batch 030 adds 120 source-linked draft questions. All additions are marked `needs_review`; review the source links and check semantic duplicates before production import. The packaged distinct draft-prompt count is 2676.


### Question bank — Build 043
Batch 031 adds 106 source-linked draft prompts. The packaged distinct draft-prompt count is 2782; all new records remain `needs_review`. See `data/question-bank-counts-build-043.md`.


### Question bank expansion — Build 044
Batch 032 adds 118 source-linked draft questions. See `data/question-bank-counts-build-044.md`. New records remain `needs_review`; import only after editorial review.


### Question bank expansion — Build 045
Batch 033 adds 115 source-linked draft questions covering Nigerian space technology, Olympic history, digital policy and university history. All remain marked `needs_review`. See `data/question-bank-counts-build-045.md`.

## Build 046 — NAIJA PLAY Universe foundation

The authenticated dashboard is now a premium esports-style Universe lobby. It surfaces the existing solo quiz, multiplayer rooms, tournaments, leaderboard, player XP/level/stats, and a mission board. A dedicated `/missions` page presents career objectives based on existing profile counters. Mission XP values are previews only; validated server-side mission rewards are a later phase. See `docs/NAIJA-PLAY-UNIVERSE-IMPLEMENTATION-PLAN.md` for the full roadmap.

## Build 060 — Cooperative Boss Battles

New route: `/naija-quest/co-op-battle`. Apply `supabase/migrations/020_cooperative_boss_battles.sql` after migrations 001–019 before using the cooperative raid system. Party members can take one turn per round against a shared boss; surviving party members receive the victory XP reward.

## Build 061 — Real-Time Party Communication

Build 061 adds a live squad chat panel and Supabase Realtime subscriptions to cooperative boss battles. Apply migration `supabase/migrations/021_quest_realtime_party_chat.sql` after migrations 001–020. Chat is restricted to party members and sent through a server-validated RPC. Realtime requires Supabase Realtime to be enabled.

## Build 062 — Party Presence

Build 062 adds live online/offline presence to the Naija Quest party page. Apply `supabase/migrations/022_quest_party_presence_rls.sql` after migrations 001–021. The party presence indicator uses Supabase Realtime Presence and requires the signed-in browser client to have the existing `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` environment variables configured.

## Build 063 — Shared Adventure Missions

Run `supabase/migrations/023_shared_party_adventure_missions.sql` after migrations 001–022. Party members can clear the adventure chapters together; the server validates answers and distributes each chapter's XP and collectible to eligible party members. See `BUILD-063-CHANGELOG.md`.

## Build 064 — Player Trading

Visit `/naija-quest/trading` to create escrow-backed item offers, accept or decline incoming offers, and cancel outgoing offers. Apply Supabase migration `024_player_item_trading.sql` after migrations 001–023. Share your account UUID with the player you want to trade with; never share passwords or authentication tokens.

## Build 065 — Guilds and Clan Championships

Adds `/naija-quest/guilds`, guild creation/joining by invite code, member rosters, leader/member roles, leader disbanding, member departure and a national guild leaderboard calculated from members' existing lifetime XP. Apply `supabase/migrations/025_guilds_clan_championships.sql` after migrations 001–024.

## Build 066 — Guild Missions & Clan Wars
- Apply `supabase/migrations/026_guild_missions_clan_wars.sql` after migration 025.
- Guild weekly XP mission progress is credited from real `profiles.total_xp` increases.
- Leaders/officers can challenge other guilds; accepted wars run for seven days and track real XP earned during the war.
- Configure a trusted scheduled invocation of `finalize_naija_quest_guild_wars()` to close elapsed wars and expire old pending challenges. This build does not configure a scheduler.

## Build 067 — National Championship Brackets
- Added `/championships` with host-controlled single-elimination brackets.
- Run `supabase/migrations/027_national_championship_brackets.sql` after migrations 001–026.
- Bracket launch requires 2, 4, 8, 16, 32 or 64 registered players. Hosts record match winners; the next round is generated when the current round is complete.

## Build 068 — National Esports League
- Added `/national-league` for state team creation, membership, rosters and XP-based standings.
- Apply `supabase/migrations/028_national_esports_league.sql` after migrations 001–027.
- League scores currently aggregate lifetime XP and wins from registered team members.

## Build 069 — National League Tournament Engine

Apply `supabase/migrations/029_national_league_fixtures.sql` after migrations 001–028. The National League now supports Season 01 fixture generation, captain-submitted results, opposing-captain confirmation, and a points table. Results remain pending until confirmed. Live Supabase execution and full production testing are still required.

## Build 070 — Match integrity
- Apply `supabase/migrations/030_league_match_integrity.sql` after migrations 001–029.
- Competing captains can attach HTTPS evidence; the opposing captain can dispute a pending result.
- Administrator review uses the trusted JWT `app_metadata.role=admin` claim and can uphold or void a disputed result.
- Configure admin claims only through trusted server-side administration.

## Build 071 — Admin & Operations Centre

- New `/admin` administrator console for national league oversight and disputed match review.
- Apply `supabase/migrations/031_admin_operations_centre.sql` after migration 030.
- Assign `app_metadata.role=admin` only through a trusted server/admin process in Supabase Auth. Do not use editable user metadata.
- Admin overview and dispute decisions independently validate the trusted JWT role claim. Decisions are recorded in `naija_admin_audit_log`.

## Build 072 — Player reports and moderation
- Added `/report-player` for confidential player incident reports.
- Added administrator report review and audit trail in `/admin`.
- Apply migration `032_player_reports_moderation.sql` after migrations 001–031.

## Build 073 — Player enforcement and appeals

Build 073 adds administrator-issued temporary suspension and permanent-ban records, player appeal submission, administrator appeal decisions, an account-status page, and audit events. Apply `supabase/migrations/033_player_enforcement_appeals.sql` after migrations 001–032. These records are not yet a platform-wide access gate: existing game mutation RPCs/server actions and active authentication sessions require additional enforcement integration before restrictions can reliably block all play.

## Build 074 — Monetisation Foundation
- Player wallet: `/wallet`
- Admin payment reconciliation: `/admin/payments`
- Apply `supabase/migrations/034_monetisation_foundation.sql` after migrations 001–033.
- Payment orders are pending records only; no gateway is connected. Do not instruct players to transfer funds until official provider integration and payment instructions are deployed.

## Build 075 — Paystack checkout

Apply `supabase/migrations/035_paystack_checkout_webhook.sql` after migration 034. Configure these server environment variables in Vercel (never expose the secret in a `NEXT_PUBLIC_` variable):

- `PAYSTACK_SECRET_KEY` — Paystack test or live secret key.
- `SUPABASE_SERVICE_ROLE_KEY` — Supabase service-role key; server-only, never commit it.
- `NEXT_PUBLIC_SITE_URL` — deployed site origin, e.g. `https://your-domain.vercel.app`.

Configure the Paystack webhook URL as `https://your-domain.example/api/payments/paystack-webhook`. Paystack signs webhook payloads with `x-paystack-signature`; the route validates the HMAC-SHA512 signature and the database RPC independently checks amount, currency, order reference and idempotency before crediting a wallet or activating membership. Start in Paystack test mode and use test credentials. Tournament entry payments remain disabled.

## Build 076 — Competitive Prize Operations
- Player prize vault: `/prizes`.
- Admin prize and payout operations: `/admin/prizes`.
- Apply `supabase/migrations/036_prize_accounting_payouts.sql` after migrations 001–035.
- This release records awards and payout approvals; it does not execute bank transfers or fund prize pools.

## Build 077 — Match scheduling and result confirmation

Apply `supabase/migrations/037_match_result_confirmation.sql` after migrations 001–036. Championship participants can submit scores; the opponent must confirm before the next bracket round is generated. Hosts can schedule pending matches. Disputed scores remain blocked pending a future review workflow. External game-score verification and notifications are not included.

## Build 078 — Tournament Dispute Resolution & Integrity

Apply `supabase/migrations/038_championship_integrity.sql` after migrations 001–037. This release adds participant evidence links, structured disputes, an administrator review queue and audited uphold/void decisions for championship matches. Evidence links must use HTTPS. The platform does not independently validate external evidence or game telemetry.

## Launch readiness — Build 078 freeze

See `docs/LAUNCH-READINESS.md` for the Vercel deployment sequence, required environment variables, migration order, Paystack test-mode checks, player acceptance tests, known limitations and go-live gate. `.env.example` now lists the server-only Paystack and Supabase service-role settings needed for the webhook; never expose those secrets to the browser.
