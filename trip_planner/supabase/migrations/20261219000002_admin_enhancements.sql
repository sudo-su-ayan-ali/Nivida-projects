-- Bharat Yatra: Admin Enhancements (Sponsored Ads, Support Queue, Attractions CMS, Analytics)
-- Migration: 20261219000002_admin_enhancements.sql

-- 1. Sponsored Ads & Featured Placements
CREATE TABLE IF NOT EXISTS public.sponsored_ads (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  sponsor_name TEXT NOT NULL,
  placement TEXT NOT NULL DEFAULT 'moments', -- 'moments', 'explore'
  image_url TEXT,
  target_url TEXT,
  destination_name TEXT NOT NULL DEFAULT 'Pan-India',
  is_active BOOLEAN NOT NULL DEFAULT true,
  impressions INTEGER NOT NULL DEFAULT 0,
  clicks INTEGER NOT NULL DEFAULT 0,
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.sponsored_ads ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read active sponsored ads" ON public.sponsored_ads;
CREATE POLICY "Public read active sponsored ads"
  ON public.sponsored_ads FOR SELECT
  TO anon, authenticated
  USING (is_active = true OR public.is_platform_operator());

DROP POLICY IF EXISTS "Operators manage sponsored ads" ON public.sponsored_ads;
CREATE POLICY "Operators manage sponsored ads"
  ON public.sponsored_ads FOR ALL
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

-- 2. Support & Flagged Content Reports Queue
CREATE TABLE IF NOT EXISTS public.support_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  reporter_email TEXT,
  target_type TEXT NOT NULL DEFAULT 'general', -- 'story', 'comment', 'user', 'general'
  target_id TEXT,
  reason TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'open', -- 'open', 'resolved', 'dismissed'
  admin_reply TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.support_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read own or operators read all support reports" ON public.support_reports;
CREATE POLICY "Users read own or operators read all support reports"
  ON public.support_reports FOR SELECT
  TO authenticated
  USING (auth.uid() = reporter_id OR public.is_platform_operator());

DROP POLICY IF EXISTS "Authenticated users create support reports" ON public.support_reports;
CREATE POLICY "Authenticated users create support reports"
  ON public.support_reports FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Operators manage support reports" ON public.support_reports;
CREATE POLICY "Operators manage support reports"
  ON public.support_reports FOR UPDATE
  TO authenticated
  USING (public.is_platform_operator())
  WITH CHECK (public.is_platform_operator());

-- 3. Audited Admin RPCs
CREATE OR REPLACE FUNCTION public.admin_toggle_ad(
  p_ad_id UUID,
  p_active BOOLEAN
)
RETURNS VOID AS $$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;
  UPDATE public.sponsored_ads SET is_active = p_active WHERE id = p_ad_id;
  PERFORM public._write_admin_audit(
    CASE WHEN p_active THEN 'activate_ad' ELSE 'pause_ad' END,
    'sponsored_ads',
    p_ad_id::text,
    jsonb_build_object('is_active', p_active)
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_reply_support_report(
  p_report_id UUID,
  p_status TEXT,
  p_reply TEXT
)
RETURNS VOID AS $$
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;
  UPDATE public.support_reports
  SET status = p_status, admin_reply = p_reply, updated_at = timezone('utc', now())
  WHERE id = p_report_id;
  PERFORM public._write_admin_audit(
    'resolve_support_report',
    'support_reports',
    p_report_id::text,
    jsonb_build_object('status', p_status, 'reply', COALESCE(p_reply, ''))
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION public.admin_bulk_verify_pending_businesses()
RETURNS INTEGER AS $$
DECLARE
  v_count INTEGER;
BEGIN
  IF NOT public.is_platform_operator() THEN
    RAISE EXCEPTION 'Forbidden: Operator role required';
  END IF;
  UPDATE public.businesses
  SET is_verified = true, verification_status = 'verified', updated_at = timezone('utc', now())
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
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.admin_toggle_ad(UUID, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_reply_support_report(UUID, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_bulk_verify_pending_businesses() TO authenticated;
