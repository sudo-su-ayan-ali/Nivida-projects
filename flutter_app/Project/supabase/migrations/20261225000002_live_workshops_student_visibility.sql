-- Allow newly registered authenticated students (before tenant assignment)
-- to view active/upcoming live workshops, while preserving tenant isolation
-- once a user belongs to a specific tenant.

DROP POLICY IF EXISTS "Tenant users view live_workshops" ON public.live_workshops;

CREATE POLICY "Tenant users view live_workshops"
  ON public.live_workshops FOR SELECT
  TO authenticated
  USING (
    public.current_user_role() = 'super_admin'
    OR public.current_tenant_id() IS NULL
    OR tenant_id = public.current_tenant_id()
  );
