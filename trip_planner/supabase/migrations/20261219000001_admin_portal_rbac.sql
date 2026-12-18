-- Bharat Yatra: Admin & Operations Portal RBAC, Audit Logs, Official Notices & RPCs
-- Migration: 20261219000001_admin_portal_rbac.sql

-- 1. Helper Functions for Server-Side Role Checks
CREATE OR REPLACE FUNCTION public.is_platform_operator()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
      AND role::text IN ('platform_admin', 'content_moderator')
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION public.is_platform_admin()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
      AND role::text = 'platform_admin'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER STABLE;

-- 2. Official Travel & Temple Notices Table
CREATE TABLE IF NOT EXISTS public.official_notices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  destination_name TEXT NOT NULL DEFAULT 'Pan-India',
  severity TEXT NOT NULL DEFAULT 'info', -- 'info', 'advisory', 'urgent'
  source_name TEXT NOT NULL,
  source_url TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  expires_at TIMESTAMPTZ,
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.official_notices ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read active official notices" ON public.official_notices;
CREATE POLICY "Public read active official notices"
  ON public.official_notices FOR SELECT
  TO anon, authenticated
  USING (is_active = true OR public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage official notices" ON public.official_notices;
CREATE POLICY "Operators manage official notices"
  ON public.official_notices FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

-- 3. Immutable Admin Audit Logs Table
CREATE TABLE IF NOT EXISTS public.admin_audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  actor_email TEXT,
  action TEXT NOT NULL,
  target_table TEXT NOT NULL,
  target_id TEXT NOT NULL,
  details JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_admin_audit_logs_created
  ON public.admin_audit_logs(created_at DESC);

ALTER TABLE public.admin_audit_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Operators read audit logs" ON public.admin_audit_logs;
CREATE POLICY "Operators read audit logs"
  ON public.admin_audit_logs FOR SELECT
  TO authenticated
  USING (public.is_platform_operator());

-- 4. Operator RLS Read/Manage Grants on Core Tables
DROP POLICY IF EXISTS "Operators read all bookings" ON public.bookings;
CREATE POLICY "Operators read all bookings"
  ON public.bookings FOR SELECT
  TO authenticated
  USING (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage all disputes" ON public.disputes;
CREATE POLICY "Operators manage all disputes"
  ON public.disputes FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage all businesses" ON public.businesses;
CREATE POLICY "Operators manage all businesses"
  ON public.businesses FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage destinations" ON public.destinations;
CREATE POLICY "Operators manage destinations"
  ON public.destinations FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage attractions" ON public.attractions;
CREATE POLICY "Operators manage attractions"
  ON public.attractions FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage all stories" ON public.yatra_stories;
CREATE POLICY "Operators manage all stories"
  ON public.yatra_stories FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage all predictions" ON public.moment_predictions;
CREATE POLICY "Operators manage all predictions"
  ON public.moment_predictions FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators read all UPI topups" ON public.yatra_upi_topups;
CREATE POLICY "Operators read all UPI topups"
  ON public.yatra_upi_topups FOR SELECT
  TO authenticated
  USING (public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage all withdrawals" ON public.yatra_withdrawal_requests;
CREATE POLICY "Operators manage all withdrawals"
  ON public.yatra_withdrawal_requests FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

-- 5. Audited Admin RPCs
CREATE OR REPLACE FUNCTION public._write_admin_audit(
  p_action TEXT,
  p_target_table TEXT,
  p_target_id TEXT,
  p_details JSONB DEFAULT '{}'::jsonb
)
RETURNS VOID AS $$
DECLARE
  v_email TEXT;
BEGIN
  SELECT email INTO v_email FROM public.profiles WHERE id = auth.uid();
  INSERT INTO public.admin_audit_logs (actor_id, actor_email, action, target_table, target_id, details)
  VALUES (auth.uid(), v_email, p_action, p_target_table, p_target_id, COALESCE(p_details, '{}'::jsonb));
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_dashboard_summary()
RETURNS JSONB AS $$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  RETURN jsonb_build_object(
    'total_users', (SELECT COUNT(*) FROM public.profiles),
    'total_businesses', (SELECT COUNT(*) FROM public.businesses),
    'pending_businesses', (SELECT COUNT(*) FROM public.businesses WHERE is_verified = false),
    'total_destinations', (SELECT COUNT(*) FROM public.destinations),
    'total_attractions', (SELECT COUNT(*) FROM public.attractions),
    'total_stories', (SELECT COUNT(*) FROM public.yatra_stories),
    'total_bookings', (SELECT COUNT(*) FROM public.bookings),
    'open_disputes', (SELECT COUNT(*) FROM public.disputes WHERE status::text IN ('open', 'under_review')),
    'pending_withdrawals', (SELECT COUNT(*) FROM public.yatra_withdrawal_requests WHERE status = 'pending'),
    'upi_topups_inr', (SELECT COALESCE(SUM(amount_inr), 0) FROM public.yatra_upi_topups WHERE status = 'completed'),
    'active_predictions', (SELECT COUNT(*) FROM public.moment_predictions WHERE status = 'active'),
    'active_notices', (SELECT COUNT(*) FROM public.official_notices WHERE is_active = true)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_update_user_role(
  p_user_id UUID,
  p_new_role user_role
)
RETURNS VOID AS $$
BEGIN
  IF NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Forbidden: platform_admin role required';
  END IF;

  UPDATE public.profiles
  SET role = p_new_role, updated_at = timezone('utc', now())
  WHERE id = p_user_id;

  PERFORM public._write_admin_audit(
    'update_user_role',
    'profiles',
    p_user_id::text,
    jsonb_build_object('new_role', p_new_role::text)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_verify_business(
  p_business_id UUID,
  p_verified BOOLEAN,
  p_notes TEXT DEFAULT NULL
)
RETURNS VOID AS $$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  UPDATE public.businesses
  SET
    is_verified = p_verified,
    verification_status = CASE WHEN p_verified THEN 'verified' ELSE 'rejected' END,
    updated_at = timezone('utc', now())
  WHERE id = p_business_id;

  PERFORM public._write_admin_audit(
    CASE WHEN p_verified THEN 'verify_business' ELSE 'reject_business' END,
    'businesses',
    p_business_id::text,
    jsonb_build_object('verified', p_verified, 'notes', COALESCE(p_notes, ''))
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_moderate_story(
  p_story_id UUID,
  p_action TEXT -- 'verify', 'unverify', 'delete'
)
RETURNS VOID AS $$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  IF p_action = 'delete' THEN
    DELETE FROM public.yatra_stories WHERE id = p_story_id;
  ELSIF p_action = 'verify' THEN
    UPDATE public.yatra_stories SET is_verified = true, updated_at = now() WHERE id = p_story_id;
  ELSE
    UPDATE public.yatra_stories SET is_verified = false, updated_at = now() WHERE id = p_story_id;
  END IF;

  PERFORM public._write_admin_audit(
    'moderate_story_' || p_action,
    'yatra_stories',
    p_story_id::text,
    jsonb_build_object('action', p_action)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_resolve_dispute(
  p_dispute_id UUID,
  p_status dispute_status,
  p_resolution_notes TEXT
)
RETURNS VOID AS $$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  UPDATE public.disputes
  SET
    status = p_status,
    resolution_notes = p_resolution_notes,
    updated_at = timezone('utc', now())
  WHERE id = p_dispute_id;

  PERFORM public._write_admin_audit(
    'resolve_dispute',
    'disputes',
    p_dispute_id::text,
    jsonb_build_object('status', p_status::text, 'notes', COALESCE(p_resolution_notes, ''))
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_process_withdrawal(
  p_withdrawal_id UUID,
  p_status TEXT -- 'approved', 'rejected', 'paid'
)
RETURNS VOID AS $$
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
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_publish_notice(
  p_title TEXT,
  p_body TEXT,
  p_destination TEXT,
  p_severity TEXT,
  p_source_name TEXT,
  p_source_url TEXT DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
  v_id UUID;
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;

  INSERT INTO public.official_notices (
    title, body, destination_name, severity, source_name, source_url, created_by
  )
  VALUES (
    trim(p_title), trim(p_body), COALESCE(NULLIF(trim(p_destination), ''), 'Pan-India'),
    COALESCE(NULLIF(trim(p_severity), ''), 'info'), trim(p_source_name), p_source_url, auth.uid()
  )
  RETURNING id INTO v_id;

  PERFORM public._write_admin_audit(
    'publish_official_notice',
    'official_notices',
    v_id::text,
    jsonb_build_object('title', p_title, 'destination', p_destination, 'severity', p_severity)
  );

  RETURN v_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.admin_dashboard_summary() TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_update_user_role(UUID, user_role) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_verify_business(UUID, BOOLEAN, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_moderate_story(UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_resolve_dispute(UUID, dispute_status, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_process_withdrawal(UUID, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_publish_notice(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT) TO authenticated;
