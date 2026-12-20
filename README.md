# Who Sabi Naija

A Nigerian trivia, multiplayer gaming, and cultural adventure platform (Naija Play universe) built with **Next.js 15**, **React 19**, **TypeScript**, and **Supabase** — configured for **Web**, **installable PWA**, and **Android APK** delivery.

## Key Features

- **WHO SABI NAIJA? Solo Arena** (`/games/who-sabi-naija`) — Timed Nigerian trivia across music, food, culture, language, football, history, geography, entertainment, and more, backed by a central Supabase question bank with local fallback.
- **Multiplayer Battle Rooms** (`/rooms`) — Private room codes, live lobby presence, and authoritative server-scored quiz matches.
- **State Wars & National Esports League** (`/state-wars`, `/national-league`) — Represent your Nigerian state, build teams, schedule fixtures, confirm results, and handle disputes.
- **Naija Quest** (`/naija-quest`) — Multi-chapter cultural adventure with story engine, combat/bosses, inventory, crafting, trading, parties, co-op battles, and guilds.
- **Tournaments & Championships** (`/tournaments`, `/championships`, `/season`) — Free bracket competitions, seasonal progression, XP, levels, missions, and global leaderboards.
- **In-App Feedback & Reviews** (`/feedback`) — Signed-in players submit 1–5 star ratings, bug reports, and ideas with automatic Web / PWA / APK platform detection. Reviews are triaged in the **Admin Control Centre** (`/admin`) with audit logging and player-visible replies.
- **Progressive Web App (PWA) & Android APK** (`/install`) — Installable web app manifest, icons, network-first service worker with offline fallback, and a one-click GitHub Actions workflow to package an Android APK via Capacitor.
- **Moderation, Safety & Optional Payments** (`/report-player`, `/admin`, `/wallet`, `/prizes`) — Role-gated admin operations (`app_metadata.role = 'admin'`), audit logs, player reports/appeals, and Paystack checkout webhook verification.

## Tech Stack

- **Frontend / Full-stack:** Next.js 15 (App Router), React 19, TypeScript
- **Backend / Database / Auth / Realtime:** Supabase (PostgreSQL + RLS + RPCs)
- **Payments (optional):** Paystack (keep in **test mode** until QA completes)
- **Hosting (recommended):** Vercel (free tier supports private GitHub repos + HTTPS)
- **Mobile:** Web Manifest + Service Worker (PWA) and Capacitor 7 (Android APK)

## Quick Start (Local Development)

```bash
npm ci
cp .env.example .env.local
# Fill in NEXT_PUBLIC_SUPABASE_URL and NEXT_PUBLIC_SUPABASE_ANON_KEY
npm run dev
```

Open `http://localhost:3000`. You can preview the sample experience at `/demo` before connecting a live Supabase project.

## Database Setup (Supabase)

1. Create a new Supabase project (staging first).
2. Run all SQL migrations in numeric order inside the Supabase **SQL Editor** or CLI:
   - `supabase/migrations/001_profiles.sql` through `039_app_feedback.sql`
   - Do **not** skip migrations on an empty database.
3. In **Authentication → URL Configuration**, set your Site URL and add your local + production redirect URLs.
4. Keep email confirmation enabled for production and configure custom SMTP before public launch.
5. Grant admin access **only** via trusted server-side `app_metadata.role = "admin"` — never through user-editable metadata.

Migration `039_app_feedback.sql` creates `public.naija_app_feedback`, enforces Row Level Security (players read their own reviews, admins read all), adds rate-limited RPCs (`submit_naija_app_feedback`, `get_naija_feedback_admin_queue`, `admin_resolve_naija_feedback`), and preserves all previous admin audit log action types.

## Deploy to Vercel (Recommended)

1. Push this repository to your **private GitHub repo**.
2. Go to [vercel.com](https://vercel.com) → **Add New → Project** → import the private repository.
3. Keep the detected **Next.js** framework preset (`npm run build`).
4. Add these Environment Variables (Preview & Production):
   - `NEXT_PUBLIC_SUPABASE_URL`
   - `NEXT_PUBLIC_SUPABASE_ANON_KEY`
   - `NEXT_PUBLIC_SITE_URL` (your deployed `https://...vercel.app` URL, no trailing slash)
   - `NEXT_PUBLIC_APK_DOWNLOAD_URL` *(optional — link to your published APK for `/install`)*
   - `PAYSTACK_SECRET_KEY` *(server-only, omit if payments are disabled for beta)*
   - `SUPABASE_SERVICE_ROLE_KEY` *(server-only, required only for Paystack webhook)*
5. Deploy a Preview first, run the checks in [`docs/LAUNCH-READINESS.md`](docs/LAUNCH-READINESS.md), then promote to Production.

Security headers and PWA caching rules for `sw.js` and `manifest.json` are preconfigured in [`vercel.json`](vercel.json).

## PWA Installation

Once deployed over HTTPS, players can visit `/install` or install directly from their browser:
- **Android (Chrome / Edge):** Tap the install prompt or menu (⋮) → **Install app**.
- **iPhone / iPad (Safari):** Tap **Share** → **Add to Home Screen**.
- **Desktop (Chrome / Edge):** Click the install icon in the address bar.

## Build the Android APK (GitHub Actions)

Because Who Sabi Naija uses Next.js Server Actions, API routes, and middleware, the Android APK wraps your live HTTPS deployment using **Capacitor 7** with a native launcher icon and offline fallback screen (`mobile-shell/index.html`).

1. Push this repository to GitHub and deploy the web app to an `https://` URL first.
2. In your GitHub repository, go to **Actions → Build Android APK → Run workflow**.
3. Enter your live `https://` app URL (for example `https://who-sabi-naija.vercel.app`) and choose `debug` (ready to sideload for beta testing) or `release-unsigned` (for signing before Google Play upload).
4. When the run finishes, download the **`who-sabi-naija-android-apk`** artifact.
5. *(Optional)* Upload the APK to a GitHub Release and set `NEXT_PUBLIC_APK_DOWNLOAD_URL` on Vercel so players see a direct download button on `/install`.

> **Tip:** To publish on Google Play later, sign the release build with your own upload keystore (never commit `.keystore` or `.jks` files to Git) or wrap the PWA using Trusted Web Activity (`bubblewrap`).

## In-App Feedback & Reviews

- Players submit reviews at **`/feedback`** with a 1–5 star rating, category, headline, message, and auto-detected platform (`web`, `pwa`, or `apk`).
- Rate-limited to **5 submissions per 24 hours** per signed-in account.
- Players see their past submissions and any reply note from the team.
- Administrators review open feedback and average ratings in **`/admin` → Feedback & review queue**.

## Security Notes

- Never commit `.env`, `.env.local`, `PAYSTACK_SECRET_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, or Android keystores.
- Only `NEXT_PUBLIC_*` variables are exposed to the browser.
- Start your public beta with payments and cash prizes **disabled** (or Paystack **test mode** only) until full end-to-end checks pass.

## Additional Documentation

- [`docs/LAUNCH-READINESS.md`](docs/LAUNCH-READINESS.md) — Pre-launch QA checklist and Paystack/admin verification steps.
- [`docs/BUILD-HISTORY-README.md`](docs/BUILD-HISTORY-README.md) — Archived build-by-build notes from Builds 006–078.
- `BUILD-046-CHANGELOG.md` … `BUILD-078-CHANGELOG.md` — Detailed historical changelogs.
