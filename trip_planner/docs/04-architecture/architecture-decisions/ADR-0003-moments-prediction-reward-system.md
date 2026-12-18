# ADR-0003: Moments-Based Prediction & Reward System

- **Status:** Accepted
- **Date:** 2026-12-17
- **Authors:** Bharat Yatra Engineering Team

## Context

`newfeatures.md` specifies a poll-style Prediction & Reward System inside the **Moments** tab with time-based locking, top-3 winner multipliers (`2x`, `1.5x`, `1x`), an in-app Points/Coins wallet, and optional points-to-money conversion/withdrawals.

## Decision

1. **Dual-Mode Compliance Architecture**:
   - Non-monetary **Points/Coins** mode is enabled by default.
   - Real-money conversion and withdrawal flows remain configurable and gated behind Indian legal/regulatory clearance.
2. **Server-Side Atomic Enforcement (`20261217000001_moments_predictions_wallet.sql`)**:
   - `yatra_wallets`, `yatra_wallet_transactions`, `moment_predictions`, `moment_prediction_options`, `moment_prediction_entries`, and `yatra_withdrawal_requests` with Row-Level Security (RLS).
   - `UNIQUE (prediction_id, user_id)` on `moment_prediction_entries` prevents duplicate participation.
   - `participate_in_prediction` `SECURITY DEFINER` RPC atomically validates deadline/status, debits wallet balance, records the entry, and increments option votes.
3. **Integrated Moments & Profile UX**:
   - Prediction cards appear directly in the **Moments** feed (`ReelsFeedScreen`) alongside posts, with a `+ Predict` creation flow and a **Wallet** screen accessible from the Profile tab.

## Consequences

- **Positive**: Reuses existing Moments feed, Riverpod state management, and Supabase RLS patterns without duplicating systems.
- **Negative / Trade-offs**: Real-money payouts must not be activated in production until legal review is signed off.
