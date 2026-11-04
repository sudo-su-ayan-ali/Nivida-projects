-- Migration: 20261104000001_discovery_postgis.sql
-- Enhances attractions schema with images and descriptions, and defines PostGIS proximity & search RPCs.

-- 1. Enable pg_trgm for vernacular fuzzy search
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- 2. Add description and image fields to attractions
ALTER TABLE public.attractions
ADD COLUMN IF NOT EXISTS description_en TEXT,
ADD COLUMN IF NOT EXISTS description_hi TEXT,
ADD COLUMN IF NOT EXISTS description_gu TEXT,
ADD COLUMN IF NOT EXISTS hero_image_url TEXT,
ADD COLUMN IF NOT EXISTS entry_fee_inr NUMERIC(10,2) DEFAULT 0.00;

-- Trigram index for fuzzy text search across vernacular names
CREATE INDEX IF NOT EXISTS idx_attractions_name_en_trgm ON public.attractions USING GIN(name_en gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_attractions_name_hi_trgm ON public.attractions USING GIN(name_hi gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_attractions_name_gu_trgm ON public.attractions USING GIN(name_gu gin_trgm_ops);

-- 3. PostGIS RPC: Get attractions sorted by proximity to user coordinates
CREATE OR REPLACE FUNCTION public.get_nearby_attractions(
    p_user_lat DOUBLE PRECISION,
    p_user_lng DOUBLE PRECISION,
    p_radius_km DOUBLE PRECISION DEFAULT 100.0,
    p_category TEXT DEFAULT NULL,
    p_destination_id UUID DEFAULT NULL
)
RETURNS TABLE (
    id UUID,
    destination_id UUID,
    name_en TEXT,
    name_hi TEXT,
    name_gu TEXT,
    category TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    opening_time TIME,
    closing_time TIME,
    darshan_timings JSONB,
    step_count INT,
    wheelchair_accessible BOOLEAN,
    ropeway_available BOOLEAN,
    doli_available BOOLEAN,
    dress_code_en TEXT,
    dress_code_hi TEXT,
    dress_code_gu TEXT,
    photography_rules_en TEXT,
    official_portal_url TEXT,
    hero_image_url TEXT,
    description_en TEXT,
    description_hi TEXT,
    description_gu TEXT,
    entry_fee_inr NUMERIC(10,2),
    distance_meters DOUBLE PRECISION,
    distance_km DOUBLE PRECISION
) AS $$
DECLARE
    user_geo GEOGRAPHY := ST_SetSRID(ST_MakePoint(p_user_lng, p_user_lat), 4326)::geography;
BEGIN
    RETURN QUERY
    SELECT
        a.id,
        a.destination_id,
        a.name_en,
        a.name_hi,
        a.name_gu,
        a.category,
        ST_Y(a.coordinates::geometry) AS latitude,
        ST_X(a.coordinates::geometry) AS longitude,
        a.opening_time,
        a.closing_time,
        a.darshan_timings,
        a.step_count,
        a.wheelchair_accessible,
        a.ropeway_available,
        a.doli_available,
        a.dress_code_en,
        a.dress_code_hi,
        a.dress_code_gu,
        a.photography_rules_en,
        a.official_portal_url,
        a.hero_image_url,
        a.description_en,
        a.description_hi,
        a.description_gu,
        a.entry_fee_inr,
        ST_Distance(a.coordinates, user_geo) AS distance_meters,
        ROUND((ST_Distance(a.coordinates, user_geo) / 1000.0)::numeric, 2)::double precision AS distance_km
    FROM public.attractions a
    WHERE a.is_active = true
      AND (p_category IS NULL OR p_category = '' OR a.category = p_category)
      AND (p_destination_id IS NULL OR a.destination_id = p_destination_id)
      AND ST_DWithin(a.coordinates, user_geo, p_radius_km * 1000.0)
    ORDER BY distance_meters ASC;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;

-- 4. PostGIS RPC: Get attractions with coordinates extracted as lat/lng
CREATE OR REPLACE FUNCTION public.get_circuit_attractions(
    p_destination_id UUID DEFAULT NULL,
    p_category TEXT DEFAULT NULL
)
RETURNS TABLE (
    id UUID,
    destination_id UUID,
    name_en TEXT,
    name_hi TEXT,
    name_gu TEXT,
    category TEXT,
    latitude DOUBLE PRECISION,
    longitude DOUBLE PRECISION,
    opening_time TIME,
    closing_time TIME,
    darshan_timings JSONB,
    step_count INT,
    wheelchair_accessible BOOLEAN,
    ropeway_available BOOLEAN,
    doli_available BOOLEAN,
    dress_code_en TEXT,
    dress_code_hi TEXT,
    dress_code_gu TEXT,
    photography_rules_en TEXT,
    official_portal_url TEXT,
    hero_image_url TEXT,
    description_en TEXT,
    description_hi TEXT,
    description_gu TEXT,
    entry_fee_inr NUMERIC(10,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        a.id,
        a.destination_id,
        a.name_en,
        a.name_hi,
        a.name_gu,
        a.category,
        ST_Y(a.coordinates::geometry) AS latitude,
        ST_X(a.coordinates::geometry) AS longitude,
        a.opening_time,
        a.closing_time,
        a.darshan_timings,
        a.step_count,
        a.wheelchair_accessible,
        a.ropeway_available,
        a.doli_available,
        a.dress_code_en,
        a.dress_code_hi,
        a.dress_code_gu,
        a.photography_rules_en,
        a.official_portal_url,
        a.hero_image_url,
        a.description_en,
        a.description_hi,
        a.description_gu,
        a.entry_fee_inr
    FROM public.attractions a
    WHERE a.is_active = true
      AND (p_destination_id IS NULL OR a.destination_id = p_destination_id)
      AND (p_category IS NULL OR p_category = '' OR a.category = p_category)
    ORDER BY a.name_en ASC;
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;
