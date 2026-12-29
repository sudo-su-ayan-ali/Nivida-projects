-- Live Workshop Sync, Real-Time Notifications, and Strict Backend Payment Verification

-- 1. Ensure every authenticated user (including Google One-Tap signups)
--    has a corresponding row in `public.users` so notifications & payments work.
CREATE OR REPLACE FUNCTION public.handle_new_auth_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_student_role_id uuid;
  v_default_tenant_id uuid;
  v_full_name text;
BEGIN
  SELECT id INTO v_student_role_id
  FROM public.roles
  WHERE name = 'student'
  LIMIT 1;

  SELECT id INTO v_default_tenant_id
  FROM public.tenants
  ORDER BY created_at ASC
  LIMIT 1;

  v_full_name := COALESCE(
    NULLIF(trim(NEW.raw_user_meta_data->>'full_name'), ''),
    NULLIF(trim(NEW.raw_user_meta_data->>'name'), ''),
    split_part(COALESCE(NEW.email, 'student'), '@', 1)
  );

  IF v_student_role_id IS NOT NULL THEN
    INSERT INTO public.users (id, tenant_id, role_id, email, full_name, is_active)
    VALUES (
      NEW.id,
      COALESCE((NEW.raw_app_meta_data->>'tenant_id')::uuid, v_default_tenant_id),
      v_student_role_id,
      COALESCE(NEW.email, ''),
      v_full_name,
      true
    )
    ON CONFLICT (id) DO NOTHING;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_profile ON auth.users;
CREATE TRIGGER on_auth_user_created_profile
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_auth_user();

-- Backfill any existing auth.users (such as Google OAuth users) into public.users
INSERT INTO public.users (id, tenant_id, role_id, email, full_name, is_active)
SELECT
  au.id,
  COALESCE(
    (au.raw_app_meta_data->>'tenant_id')::uuid,
    (SELECT id FROM public.tenants ORDER BY created_at ASC LIMIT 1)
  ),
  (SELECT id FROM public.roles WHERE name = 'student' LIMIT 1),
  COALESCE(au.email, ''),
  COALESCE(
    NULLIF(trim(au.raw_user_meta_data->>'full_name'), ''),
    NULLIF(trim(au.raw_user_meta_data->>'name'), ''),
    split_part(COALESCE(au.email, 'student'), '@', 1)
  ),
  true
FROM auth.users au
WHERE NOT EXISTS (
  SELECT 1 FROM public.users pu WHERE pu.id = au.id
)
AND EXISTS (SELECT 1 FROM public.roles WHERE name = 'student');

-- 2. Enhance `public.live_workshops` with status, course_code, price_inr
ALTER TABLE public.live_workshops
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'upcoming'
    CHECK (status IN ('draft', 'upcoming', 'live', 'completed')),
  ADD COLUMN IF NOT EXISTS course_code text,
  ADD COLUMN IF NOT EXISTS price_inr int NOT NULL DEFAULT 1999;

-- Protect `meeting_url` from direct SELECT by clients — only Edge Functions
-- (service_role) may read and return `meeting_url` after payment verification.
REVOKE SELECT ON public.live_workshops FROM anon, authenticated;
GRANT SELECT (
  id,
  tenant_id,
  course_id,
  course_code,
  title,
  description,
  host_id,
  status,
  price_inr,
  scheduled_at,
  duration_minutes,
  created_at
) ON public.live_workshops TO authenticated;

-- 3. Backend-enforced `public.verified_payments` table
CREATE TABLE IF NOT EXISTS public.verified_payments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  course_code text NOT NULL,
  workshop_id uuid REFERENCES public.live_workshops(id) ON DELETE SET NULL,
  razorpay_payment_id text NOT NULL UNIQUE,
  razorpay_order_id text,
  amount_paise int NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'verified'
    CHECK (status IN ('verified', 'refunded', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_verified_payments_user_course
  ON public.verified_payments (user_id, course_code, status);

ALTER TABLE public.verified_payments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users view own verified_payments" ON public.verified_payments;
CREATE POLICY "Users view own verified_payments"
  ON public.verified_payments FOR SELECT
  TO authenticated
  USING (
    user_id = auth.uid()
    OR public.current_user_role() = 'super_admin'
    OR (
      tenant_id = public.current_tenant_id()
      AND public.current_user_role() IN ('master_admin', 'admin')
    )
  );

-- Note: No INSERT/UPDATE/DELETE policies for `authenticated` or `anon`!
-- Only Edge Functions using `service_role` can record verified payments.

-- 4. Enable Supabase Realtime publication for live updates across all browsers
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'live_workshops'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.live_workshops;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'verified_payments'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.verified_payments;
  END IF;
END
$$;
