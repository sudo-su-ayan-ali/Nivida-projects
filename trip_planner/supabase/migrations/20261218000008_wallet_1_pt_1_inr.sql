-- Bharat Yatra: Enforce 1 Point = ₹1 Rule (100 Points = ₹100) + Wallet Spend RPC
-- Migration: 20261218000008_wallet_1_pt_1_inr.sql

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

  -- 1 Point = ₹1 (100 Points = ₹100)
  v_points := ROUND(p_amount_inr)::INTEGER;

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

-- Atomic RPC to spend wallet points on bookings/services (1 pt = ₹1)
CREATE OR REPLACE FUNCTION public.debit_wallet_points(
  p_points INTEGER,
  p_description TEXT
)
RETURNS JSONB AS $$
DECLARE
  v_uid UUID := auth.uid();
  v_current_balance INTEGER;
  v_new_balance INTEGER;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;
  IF p_points IS NULL OR p_points <= 0 THEN
    RAISE EXCEPTION 'Invalid points amount';
  END IF;

  SELECT points_balance INTO v_current_balance
  FROM public.yatra_wallets
  WHERE user_id = v_uid
  FOR UPDATE;

  IF v_current_balance IS NULL OR v_current_balance < p_points THEN
    RAISE EXCEPTION 'Insufficient wallet points balance';
  END IF;

  UPDATE public.yatra_wallets
  SET
    points_balance = points_balance - p_points,
    updated_at = timezone('utc', now())
  WHERE user_id = v_uid
  RETURNING points_balance INTO v_new_balance;

  INSERT INTO public.yatra_wallet_transactions (
    user_id, type, description, points_delta, inr_delta
  )
  VALUES (
    v_uid,
    'payment',
    COALESCE(NULLIF(trim(p_description), ''), 'Wallet Points Payment'),
    -p_points,
    -p_points::NUMERIC
  );

  RETURN jsonb_build_object(
    'points_debited', p_points,
    'points_balance', v_new_balance
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.debit_wallet_points(INTEGER, TEXT) TO authenticated;
