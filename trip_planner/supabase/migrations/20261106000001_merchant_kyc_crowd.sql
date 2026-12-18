-- Migration: Sprint 5 - Merchant KYC, Commercial Services & Live Crowd Reports
-- Author: Bharat Yatra Platform Engineering
-- Date: 2026-11-06

-- 1. Extend Businesses Table
ALTER TABLE public.businesses
ADD COLUMN IF NOT EXISTS operating_town TEXT NOT NULL DEFAULT 'mount_abu',
ADD COLUMN IF NOT EXISTS description TEXT,
ADD COLUMN IF NOT EXISTS address TEXT,
ADD COLUMN IF NOT EXISTS kyc_status TEXT NOT NULL DEFAULT 'not_submitted',
ADD COLUMN IF NOT EXISTS kyc_document_type TEXT,
ADD COLUMN IF NOT EXISTS kyc_document_url TEXT,
ADD COLUMN IF NOT EXISTS pricing_details JSONB NOT NULL DEFAULT '{}'::jsonb,
ADD COLUMN IF NOT EXISTS rating NUMERIC(3,2) NOT NULL DEFAULT 5.0,
ADD COLUMN IF NOT EXISTS review_count INT NOT NULL DEFAULT 0;

-- 2. Create Crowd Reports Table
CREATE TABLE IF NOT EXISTS public.crowd_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    attraction_id UUID NOT NULL REFERENCES public.attractions(id) ON DELETE CASCADE,
    reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    wait_time_minutes INT NOT NULL CHECK (wait_time_minutes >= 0),
    crowd_density TEXT NOT NULL CHECK (crowd_density IN ('low', 'moderate', 'heavy')),
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_crowd_reports_attraction ON public.crowd_reports(attraction_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_crowd_reports_reporter ON public.crowd_reports(reporter_id);

-- Enable RLS on crowd_reports
ALTER TABLE public.crowd_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "crowd_reports_select_public" ON public.crowd_reports;
CREATE POLICY "crowd_reports_select_public" ON public.crowd_reports
    FOR SELECT TO public USING (true);

DROP POLICY IF EXISTS "crowd_reports_insert_authenticated" ON public.crowd_reports;
CREATE POLICY "crowd_reports_insert_authenticated" ON public.crowd_reports
    FOR INSERT TO authenticated WITH CHECK (auth.uid() = reporter_id);

-- 3. Provision Private KYC Storage Bucket
INSERT INTO storage.buckets (id, name, public)
VALUES ('merchant-kyc', 'merchant-kyc', false)
ON CONFLICT (id) DO UPDATE SET public = false;

-- Storage RLS: Merchants can upload only into their own folder {user_id}/{filename}
DROP POLICY IF EXISTS "merchant_kyc_upload_own" ON storage.objects;
CREATE POLICY "merchant_kyc_upload_own" ON storage.objects
    FOR INSERT TO authenticated
    WITH CHECK (
        bucket_id = 'merchant-kyc'
        AND (storage.foldername(name))[1] = auth.uid()::text
    );

-- Storage RLS: Read restricted to owner or admin/moderator
DROP POLICY IF EXISTS "merchant_kyc_read_owner_or_moderator" ON storage.objects;
CREATE POLICY "merchant_kyc_read_owner_or_moderator" ON storage.objects
    FOR SELECT TO authenticated
    USING (
        bucket_id = 'merchant-kyc'
        AND (
            (storage.foldername(name))[1] = auth.uid()::text
            OR EXISTS (
                SELECT 1 FROM public.profiles
                WHERE id = auth.uid()
                AND role::text IN ('admin', 'compliance_moderator')
            )
        )
    );

-- 4. RPC: Submit Crowd Report with 1.5km Geofence Check
CREATE OR REPLACE FUNCTION public.submit_crowd_report(
    p_attraction_id UUID,
    p_wait_time_minutes INT,
    p_crowd_density TEXT,
    p_latitude DOUBLE PRECISION,
    p_longitude DOUBLE PRECISION
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, postgis, extensions
AS $$
DECLARE
    v_attraction_coords geometry;
    v_report_point geometry;
    v_distance_meters DOUBLE PRECISION;
    v_report_id UUID;
BEGIN
    -- Ensure user is authenticated
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Authentication required to submit crowd reports.';
    END IF;

    -- Fetch attraction coordinate
    SELECT coordinates INTO v_attraction_coords
    FROM public.attractions
    WHERE id = p_attraction_id;

    IF v_attraction_coords IS NULL THEN
        RAISE EXCEPTION 'Attraction not found.';
    END IF;

    -- Calculate distance
    v_report_point := ST_SetSRID(ST_MakePoint(p_longitude, p_latitude), 4326);
    v_distance_meters := ST_Distance(v_attraction_coords::geography, v_report_point::geography);

    -- Geofence check: Pilgrim must be within 1,500m of temple
    IF v_distance_meters > 1500 THEN
        RETURN jsonb_build_object(
            'success', false,
            'message', 'You must be within 1.5 km of the temple to report live crowd wait times.',
            'distance_meters', round(v_distance_meters::numeric, 1)
        );
    END IF;

    -- Insert verified report
    INSERT INTO public.crowd_reports (
        attraction_id,
        reporter_id,
        wait_time_minutes,
        crowd_density,
        latitude,
        longitude
    )
    VALUES (
        p_attraction_id,
        auth.uid(),
        p_wait_time_minutes,
        p_crowd_density,
        p_latitude,
        p_longitude
    )
    RETURNING id INTO v_report_id;

    RETURN jsonb_build_object(
        'success', true,
        'report_id', v_report_id,
        'distance_meters', round(v_distance_meters::numeric, 1)
    );
END;
$$;

-- 5. RPC: Get Live Crowd Status (Moving Average over last 3 hours)
CREATE OR REPLACE FUNCTION public.get_attraction_crowd_status(p_attraction_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, postgis, extensions
AS $$
DECLARE
    v_avg_wait_time INT;
    v_report_count INT;
    v_dominant_density TEXT;
    v_latest_report TIMESTAMPTZ;
BEGIN
    SELECT
        ROUND(AVG(wait_time_minutes))::INT,
        COUNT(*)::INT,
        MAX(created_at)
    INTO v_avg_wait_time, v_report_count, v_latest_report
    FROM public.crowd_reports
    WHERE attraction_id = p_attraction_id
      AND created_at >= now() - INTERVAL '3 hours';

    IF v_report_count IS NULL OR v_report_count = 0 THEN
        RETURN jsonb_build_object(
            'has_live_data', false,
            'wait_time_minutes', 15,
            'crowd_density', 'low',
            'report_count', 0,
            'last_reported_at', null
        );
    END IF;

    -- Mode of crowd_density
    SELECT crowd_density INTO v_dominant_density
    FROM public.crowd_reports
    WHERE attraction_id = p_attraction_id
      AND created_at >= now() - INTERVAL '3 hours'
    GROUP BY crowd_density
    ORDER BY count(*) DESC
    LIMIT 1;

    RETURN jsonb_build_object(
        'has_live_data', true,
        'wait_time_minutes', v_avg_wait_time,
        'crowd_density', v_dominant_density,
        'report_count', v_report_count,
        'last_reported_at', v_latest_report
    );
END;
$$;
