# NAIJA PLAY — Launch Readiness (Build 078)

This is a deployment and controlled-beta checklist, not a claim that the app has passed production QA. The supplied archive has not been connected to a live Supabase project, Paystack account, or Vercel deployment in this environment.

## Release decision

- Freeze feature development at Build 078 while launch testing is completed.
- First launch should be a controlled beta with payments and cash prizes disabled or kept in provider test mode.
- Do not advertise cash prizes, withdrawals, or fully effective account bans until their end-to-end controls have been independently tested.

## 1. Required accounts and secrets

Create a Supabase project and a Vercel project. If enabling payment checkout, create a Paystack account and use its TEST credentials first.

Configure these Vercel environment variables for Preview and Production as appropriate:

| Variable | Required for | Secret? |
|---|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | Supabase client/server connection | No |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Supabase client/server connection | No |
| `NEXT_PUBLIC_SITE_URL` | Absolute Paystack callback URL | No |
| `PAYSTACK_SECRET_KEY` | Paystack checkout and webhook signature verification | Yes |
| `SUPABASE_SERVICE_ROLE_KEY` | Trusted payment webhook RPC | Yes |

Never put `PAYSTACK_SECRET_KEY` or `SUPABASE_SERVICE_ROLE_KEY` in browser code, source control, screenshots, or a `NEXT_PUBLIC_` variable. Rotate any secret that has been exposed.

## 2. Database migrations

Review and apply Supabase migrations in numeric order from `supabase/migrations/001_profiles.sql` through `038_championship_integrity.sql`. Apply them to a fresh staging project first. Review each SQL file and inspect Supabase logs after execution. Do not skip migrations or apply only the newest migration to an empty database.

After migrations, verify authentication, Row Level Security, database functions, realtime settings used by party chat/presence, and trusted admin role claims. Assign admin claims only through a trusted administrative process; never let a user set their own `app_metadata.role`.

## 3. Vercel deployment

1. Push the extracted project to a private GitHub repository.
2. In Vercel, choose **Add New → Project** and import that repository.
3. Keep the detected Next.js framework settings and the default build command (`npm run build`).
4. Add the environment variables above. For the first beta, omit payment secrets if payments are disabled.
5. Deploy to a Preview URL first.
6. Run the staging checks below. Only then promote/deploy to Production.
7. Set `NEXT_PUBLIC_SITE_URL` to the final production origin and redeploy after changing it.
8. Add a custom domain later if desired; first confirm the `*.vercel.app` deployment works.

## 4. Paystack test-mode checks

Do not enable live keys until all of these pass in a non-production/staging environment:

- Checkout initialization returns a provider authorization URL.
- A successful test payment triggers the configured webhook.
- Invalid webhook signatures are rejected.
- Wrong amount, currency, or reference cannot credit an account.
- Duplicate webhook deliveries do not double-credit a wallet or activate duplicate memberships.
- Failed/cancelled payments do not credit a wallet.
- Payment return page does not itself mark a transaction as paid.
- Service-role key is present only in server environment variables.

Webhook URL: `https://YOUR-DOMAIN/api/payments/paystack-webhook`.

## 5. Required player acceptance tests

Use separate test accounts for ordinary player A, ordinary player B, and administrator:

- Sign up, email confirmation, sign in/out, password reset and profile updates.
- Dashboard navigation and mobile layout on Android.
- WHO SABI NAIJA? gameplay, scoring, XP and history.
- Create/join rooms and test multiplayer with two accounts.
- Tournament registration, match scheduling, score submission, opponent confirmation, evidence submission and dispute review.
- Naija Quest inventory, crafting, party/co-op and guild flows.
- Friend/social interactions, missions, rewards and leaderboards.
- Player reports, appeal submission and admin review.
- Verify a non-admin cannot open admin routes or invoke admin RPCs directly.
- Verify a player cannot modify another player's records or wallet.

## 6. Known limitations to resolve before monetised public launch

- Build 073 enforcement records are not yet a complete platform-wide gate for every game mutation and active session. Do not claim suspensions/bans reliably prevent all play until this is integrated and tested.
- Build 078 evidence is based on external HTTPS links; the platform does not independently validate game telemetry or evidence authenticity.
- Prize payout administration records decisions and transfer references; it does not send bank transfers.
- Paystack live mode and real transactions have not been tested in this release environment.
- A successful static/ZIP check is not a substitute for `npm ci`, `npm run build`, browser testing, Supabase staging tests, or security review.

## 7. Go-live gate

Proceed from staging to a small invite-only beta only when the production build succeeds, migrations complete cleanly, critical player/admin tests pass, and no high-severity security or data-integrity issues remain. Keep live payments, withdrawals, and cash-prize promises disabled until their full financial and compliance workflows are verified.

## 8. Support and operations

Before inviting players, decide who monitors Vercel deployment logs, Supabase database/auth logs, payment webhook failures, player reports and support requests. Prepare a rollback plan and a database backup/restore procedure. Do not perform destructive schema changes on production without a verified backup.

## 9. Build 079 additions (Who Sabi Naija packaging)

- Apply `supabase/migrations/039_app_feedback.sql` after `038_championship_integrity.sql` to enable the `/feedback` review form, the `/admin` Feedback & review queue, and the restored full `naija_admin_audit_log_action_check` allow-list.
- Verify `/manifest.json`, `/sw.js`, `/offline.html`, and `/install` load cleanly over HTTPS on Vercel.
- After deploying the live HTTPS URL, run **Actions → Build Android APK** on GitHub to generate the installable Android APK artifact, and optionally set `NEXT_PUBLIC_APK_DOWNLOAD_URL` on Vercel.

