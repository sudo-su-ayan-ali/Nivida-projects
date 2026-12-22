-- Admin RPC to settle an active prediction market and log to admin_audit_logs
CREATE OR REPLACE FUNCTION public.admin_settle_prediction(
  p_market_id UUID,
  p_winning_option TEXT,
  p_notes TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Forbidden: platform_admin role required';
  END IF;

  UPDATE public.prediction_markets
  SET
    status = 'settled',
    winning_option = p_winning_option,
    settled_at = NOW()
  WHERE id = p_market_id;

  PERFORM public.log_admin_action(
    'settle_prediction',
    'prediction_markets',
    p_market_id::text,
    jsonb_build_object(
      'winning_option', p_winning_option,
      'notes', COALESCE(p_notes, '')
    )
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_settle_prediction(UUID, TEXT, TEXT) TO authenticated;
