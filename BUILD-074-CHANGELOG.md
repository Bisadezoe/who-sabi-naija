# NAIJA PLAY Build 074 — Monetisation Foundation

## Added
- NGN-denominated membership plan catalogue (amounts stored in kobo).
- Authenticated player payment-order creation for wallet top-ups and premium memberships.
- Player wallet page at `/wallet` with balance, ledger, membership and recent orders.
- Append-only style wallet ledger records for verified wallet top-ups, with unique transaction references.
- Administrator-only payment reconciliation page at `/admin/payments`.
- Admin reconciliation records verified payments or marks pending orders failed; successful wallet top-ups credit the ledger once, and successful membership orders activate/extend membership.
- Admin audit events for payment verification and failure.
- RLS policies restrict player-visible financial records to the owning player; privileged mutations are performed through security-definer RPCs with trusted JWT admin-role checks.

## Important limitations
- No payment provider is integrated. Creating an order does not collect money or provide a payment link.
- Admins must independently verify a bank/provider transaction before marking an order paid.
- Tournament entry fees are intentionally disabled until tournament pricing and eligibility rules are configured.
- No withdrawals, cash prizes, refunds, or real-money gameplay are enabled.
- Review financial, consumer-protection, tax, privacy and payment-provider requirements before accepting live payments.

## Database
Apply `supabase/migrations/034_monetisation_foundation.sql` after migrations 001–033.

## Validation
Static TypeScript/TSX syntax checks, SQL structural assertions, CSS brace balance and ZIP integrity are recorded in the release notes after execution. Full Next.js production build and live Supabase/payment tests are not claimed.
