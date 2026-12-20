# NAIJA PLAY Build 075 — Paystack Checkout Integration

## Added
- Server-side Paystack transaction initialization for wallet top-ups and memberships.
- Signed webhook endpoint at `/api/payments/paystack-webhook` using HMAC-SHA512 and constant-time signature comparison.
- Service-role-only database verification RPC checks order reference, exact amount, NGN currency, pending status and provider transaction ID.
- Idempotent processing: duplicate successful webhook for the same provider transaction does not double-credit the wallet.
- Payment return page at `/wallet/payment-return`; browser redirect is explicitly not treated as proof of payment.
- Environment-variable and webhook setup documentation.

## Migration
Apply `supabase/migrations/035_paystack_checkout_webhook.sql` after 034.

## Configuration required
`PAYSTACK_SECRET_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, and `NEXT_PUBLIC_SITE_URL`. Configure Paystack webhook to `/api/payments/paystack-webhook`. Keep all secrets server-side.

## Limitations
- No provider credentials or live transactions were available for end-to-end testing.
- Tournament entry fees remain disabled.
- Test in Paystack test mode before live mode; configure webhook URL in the Paystack dashboard.
