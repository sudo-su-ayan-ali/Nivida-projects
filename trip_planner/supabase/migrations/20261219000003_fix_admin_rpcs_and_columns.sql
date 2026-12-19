-- Fix column mismatches in admin RPCs discovered via live schema audit
-- 1. Add processed_at to yatra_withdrawal_requests if missing
ALTER TABLE public.yatra_withdrawal_requests
  ADD COLUMN IF NOT EXISTS processed_at TIMESTAMPTZ;

-- 2. Fix admin_verify_business: public.businesses uses kyc_status, not verification_status
CREATE OR REPLACE FUNCTION public.admin_verify_business(
  p_business_id uuid,
  p_verified boolean,
  p_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  UPDATE public.businesses
  SET
    is_verified = p_verified,
    kyc_status = CASE WHEN p_verified THEN 'verified' ELSE 'rejected' END,
    updated_at = timezone('utc', now())
  WHERE id = p_business_id;

  PERFORM public._write_admin_audit(
    CASE WHEN p_verified THEN 'verify_business' ELSE 'reject_business' END,
    'businesses',
    p_business_id::text,
    jsonb_build_object('verified', p_verified, 'notes', COALESCE(p_notes, ''))
  );
END;
$function$;

-- 3. Fix admin_bulk_verify_pending_businesses: use kyc_status
CREATE OR REPLACE FUNCTION public.admin_bulk_verify_pending_businesses()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
DECLARE
  v_count INTEGER;
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  UPDATE public.businesses
  SET is_verified = true, kyc_status = 'verified', updated_at = timezone('utc', now())
  WHERE is_verified = false;
  GET DIAGNOSTICS v_count = ROW_COUNT;

  PERFORM public._write_admin_audit(
    'bulk_verify_businesses',
    'businesses',
    'batch',
    jsonb_build_object('verified_count', v_count)
  );
  RETURN v_count;
END;
$function$;

-- 4. Fix admin_resolve_dispute: public.disputes has resolved_at, not updated_at
CREATE OR REPLACE FUNCTION public.admin_resolve_dispute(
  p_dispute_id uuid,
  p_status dispute_status,
  p_resolution_notes text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  UPDATE public.disputes
  SET
    status = p_status,
    resolution_notes = p_resolution_notes,
    resolved_at = CASE
      WHEN p_status::text IN ('resolved', 'dismissed') THEN timezone('utc', now())
      ELSE resolved_at
    END
  WHERE id = p_dispute_id;

  PERFORM public._write_admin_audit(
    'resolve_dispute',
    'disputes',
    p_dispute_id::text,
    jsonb_build_object('status', p_status::text, 'notes', COALESCE(p_resolution_notes, ''))
  );
END;
$function$;

-- 5. Ensure admin_process_withdrawal sets processed_at cleanly
CREATE OR REPLACE FUNCTION public.admin_process_withdrawal(
  p_withdrawal_id uuid,
  p_status text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $function$
BEGIN
  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Forbidden: platform_admin role required';
  END IF;

  UPDATE public.yatra_withdrawal_requests
  SET status = p_status, processed_at = timezone('utc', now())
  WHERE id = p_withdrawal_id;

  PERFORM public._write_admin_audit(
    'process_withdrawal',
    'yatra_withdrawal_requests',
    p_withdrawal_id::text,
    jsonb_build_object('status', p_status)
  );
END;
$function$;
