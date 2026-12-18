-- Migration: Lock down public.app_secrets so only service_role (Edge Functions) can read secrets.
-- Removes client-side anon/authenticated SELECT access.

DROP POLICY IF EXISTS "app_secrets_read_all" ON public.app_secrets;
