-- Migration: Runtime App Secrets / Configuration Table
-- Stores non-privileged runtime API keys (e.g., gemini_api_key) in Supabase
-- instead of hardcoding them in the Flutter client bundle.

CREATE TABLE IF NOT EXISTS public.app_secrets (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  description TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.app_secrets ENABLE ROW LEVEL SECURITY;

-- Allow client apps (anon & authenticated) to read runtime config keys
DROP POLICY IF EXISTS "app_secrets_read_all" ON public.app_secrets;
CREATE POLICY "app_secrets_read_all"
  ON public.app_secrets
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- Note: INSERT / UPDATE / DELETE are restricted to service_role (no client write policies).
