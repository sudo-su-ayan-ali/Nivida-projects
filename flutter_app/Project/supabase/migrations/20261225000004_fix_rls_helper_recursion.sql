-- Fix infinite RLS recursion in `public.current_user_role()` and `public.current_tenant_id()`.
-- Because policies on `public.users` call `public.current_user_role()` and
-- `public.current_tenant_id()`, these helper functions MUST be `SECURITY DEFINER`
-- so querying `public.users` inside them bypasses RLS instead of recursing.

CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    NULLIF(auth.jwt()->>'user_role', ''),
    (
      SELECT r.name
      FROM public.users u
      JOIN public.roles r ON r.id = u.role_id
      WHERE u.id = auth.uid()
      LIMIT 1
    )
  );
$$;

CREATE OR REPLACE FUNCTION public.current_tenant_id()
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    NULLIF(auth.jwt()->>'tenant_id', '')::uuid,
    (
      SELECT u.tenant_id
      FROM public.users u
      WHERE u.id = auth.uid()
      LIMIT 1
    )
  );
$$;
