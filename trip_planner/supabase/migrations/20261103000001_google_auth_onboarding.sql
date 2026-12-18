-- Bharat Yatra: Google OAuth & First-Time Pilgrim Profile Onboarding
-- Migration: 20261103000001_google_auth_onboarding.sql

-- 1. Add onboarding profile completion columns to profiles
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS avatar_url TEXT,
ADD COLUMN IF NOT EXISTS home_city TEXT,
ADD COLUMN IF NOT EXISTS has_seniors_or_children BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN IF NOT EXISTS profile_completed BOOLEAN NOT NULL DEFAULT false;

-- 2. Enhanced handle_new_user trigger supporting Google OAuth metadata
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (
        id,
        email,
        full_name,
        avatar_url,
        phone,
        locale,
        role,
        dietary_preference,
        profile_completed
    )
    VALUES (
        NEW.id,
        COALESCE(NEW.email, ''),
        COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name', ''),
        COALESCE(NEW.raw_user_meta_data->>'avatar_url', NEW.raw_user_meta_data->>'picture', ''),
        NEW.phone,
        COALESCE(NEW.raw_user_meta_data->>'locale', 'en'),
        'traveller',
        'general',
        false
    )
    ON CONFLICT (id) DO UPDATE SET
        email = EXCLUDED.email,
        full_name = CASE WHEN profiles.full_name IS NULL OR profiles.full_name = '' THEN EXCLUDED.full_name ELSE profiles.full_name END,
        avatar_url = CASE WHEN profiles.avatar_url IS NULL OR profiles.avatar_url = '' THEN EXCLUDED.avatar_url ELSE profiles.avatar_url END,
        updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Dedicated procedure for first-time profile completion
CREATE OR REPLACE FUNCTION public.complete_user_profile(
    p_phone TEXT,
    p_full_name TEXT,
    p_home_city TEXT,
    p_dietary_preference dietary_preference,
    p_has_seniors_or_children BOOLEAN
)
RETURNS public.profiles AS $$
DECLARE
    v_profile public.profiles;
BEGIN
    UPDATE public.profiles
    SET
        phone = p_phone,
        full_name = p_full_name,
        home_city = p_home_city,
        dietary_preference = p_dietary_preference,
        has_seniors_or_children = p_has_seniors_or_children,
        profile_completed = true,
        updated_at = now()
    WHERE id = auth.uid()
    RETURNING * INTO v_profile;

    RETURN v_profile;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
