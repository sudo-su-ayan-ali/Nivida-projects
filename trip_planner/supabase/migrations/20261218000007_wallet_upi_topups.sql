-- Bharat Yatra: UPI Wallet Top-Up & Points Purchase Transactions
-- Migration: 20261218000007_wallet_upi_topups.sql

CREATE TABLE IF NOT EXISTS public.yatra_upi_topups (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount_inr NUMERIC(12, 2) NOT NULL CHECK (amount_inr >= 10),
  points_credited INTEGER NOT NULL CHECK (points_credited > 0),
  upi_vpa TEXT NOT NULL,
  upi_txn_ref TEXT NOT NULL,
  razorpay_order_id TEXT,
  status TEXT NOT NULL DEFAULT 'completed', -- 'pending', 'completed', 'failed'
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_yatra_upi_topups_user
  ON public.yatra_upi_topups(user_id, created_at DESC);

ALTER TABLE public.yatra_upi_topups ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read own UPI topups" ON public.yatra_upi_topups;
CREATE POLICY "Users read own UPI topups"
  ON public.yatra_upi_topups FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users insert own UPI topups" ON public.yatra_upi_topups;
CREATE POLICY "Users insert own UPI topups"
  ON public.yatra_upi_topups FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

-- Atomic RPC: records UPI top-up, logs wallet transaction, and credits points (10 pts = ₹1)
CREATE OR REPLACE FUNCTION public.credit_wallet_via_upi(
  p_amount_inr NUMERIC,
  p_upi_vpa TEXT,
  p_upi_txn_ref TEXT,
  p_order_id TEXT DEFAULT NULL
)
RETURNS JSONB AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_points INTEGER;
  v_new_balance INTEGER;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF p_amount_inr IS NULL OR p_amount_inr < 10 THEN
    RAISE EXCEPTION 'Minimum UPI top-up is ₹10';
  END IF;

  v_points := ROUND(p_amount_inr * 10)::INTEGER;

  INSERT INTO public.yatra_wallets (user_id, points_balance)
  VALUES (v_uid, 0)
  ON CONFLICT (user_id) DO NOTHING;

  UPDATE public.yatra_wallets
  SET
    points_balance = points_balance + v_points,
    updated_at = timezone('utc', now())
  WHERE user_id = v_uid
  RETURNING points_balance INTO v_new_balance;

  INSERT INTO public.yatra_upi_topups (
    user_id, amount_inr, points_credited, upi_vpa, upi_txn_ref, razorpay_order_id, status
  )
  VALUES (
    v_uid, p_amount_inr, v_points, trim(p_upi_vpa), trim(p_upi_txn_ref), p_order_id, 'completed'
  );

  INSERT INTO public.yatra_wallet_transactions (
    user_id, type, description, points_delta, inr_delta
  )
  VALUES (
    v_uid,
    'upi_topup',
    format('UPI Top-Up ₹%s (%s)', p_amount_inr, trim(p_upi_vpa)),
    v_points,
    p_amount_inr
  );

  RETURN jsonb_build_object(
    'points_credited', v_points,
    'points_balance', v_new_balance
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.credit_wallet_via_upi(NUMERIC, TEXT, TEXT, TEXT) TO authenticated;
