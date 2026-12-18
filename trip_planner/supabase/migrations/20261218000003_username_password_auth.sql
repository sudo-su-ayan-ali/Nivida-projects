-- Bharat Yatra: Username + Email/Password Fallback Authentication (Instagram-style)
-- Migration: 20261218000003_username_password_auth.sql

-- 1. Add unique case-insensitive username column to profiles
ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS username TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS profiles_username_lower_uidx
  ON public.profiles (lower(username))
  WHERE username IS NOT NULL AND username <> '';

-- 2. Update handle_new_user trigger to persist username from signup metadata
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
    v_username TEXT;
BEGIN
    v_username := NULLIF(lower(trim(COALESCE(NEW.raw_user_meta_data->>'username', ''))), '');

    INSERT INTO public.profiles (
        id,
        email,
        username,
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
        v_username,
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
        username = CASE WHEN profiles.username IS NULL OR profiles.username = '' THEN EXCLUDED.username ELSE profiles.username END,
        full_name = CASE WHEN profiles.full_name IS NULL OR profiles.full_name = '' THEN EXCLUDED.full_name ELSE profiles.full_name END,
        avatar_url = CASE WHEN profiles.avatar_url IS NULL OR profiles.avatar_url = '' THEN EXCLUDED.avatar_url ELSE profiles.avatar_url END,
        updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 3. Resolve username or email to login email for signInWithPassword
CREATE OR REPLACE FUNCTION public.resolve_login_email(p_identifier TEXT)
RETURNS TEXT AS $$
DECLARE
    v_clean TEXT;
    v_email TEXT;
BEGIN
    v_clean := lower(trim(COALESCE(p_identifier, '')));
    IF v_clean = '' THEN
        RETURN NULL;
    END IF;

    IF position('@' IN v_clean) > 0 THEN
        RETURN v_clean;
    END IF;

    SELECT email INTO v_email
    FROM public.profiles
    WHERE lower(username) = v_clean
      AND email IS NOT NULL
      AND email <> ''
    LIMIT 1;

    RETURN v_email;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

REVOKE ALL ON FUNCTION public.resolve_login_email(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.resolve_login_email(TEXT) TO anon, authenticated;
