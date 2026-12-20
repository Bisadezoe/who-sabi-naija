# NAIJA PLAY Build 076 — Competitive Prize Operations

## Added
- `/prizes`: player prize history and payout-request form.
- `/admin/prizes`: administrator prize-award and payout-review workspace.
- Migration `036_prize_accounting_payouts.sql` adds immutable tournament prize award records and payout request records.
- Admin-only RPCs award prizes only for completed tournaments and verified participants; payout review is separately authorised and audited.
- Player payout requests collect account holder name, bank name and only the final four account digits. Full account numbers are deliberately not stored.
- Payout status flow: pending → approved → paid, or pending → rejected. Rejected awards return to available for a new request.

## Important limitations
- This release does not charge tournament entry fees or create a funded prize pool.
- It does not execute bank transfers or Paystack payouts. Administrators must independently make and verify transfers before marking a request paid, entering the external reference.
- Awarding a prize requires the tournament to be marked `completed` and the recipient to be registered as a participant.
- Full Next.js production build and live Supabase tests have not been run in this environment.

## Installation
Apply `supabase/migrations/036_prize_accounting_payouts.sql` after migrations 001–035.
