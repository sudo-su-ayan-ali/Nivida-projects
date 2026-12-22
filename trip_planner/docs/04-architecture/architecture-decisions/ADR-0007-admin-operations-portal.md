# ADR-0007: Admin & Operations Web Portal (Module 8)

- **Status:** Accepted
- **Date:** 2026-12-19
- **Decision Makers:** Engineering, Product & Security

## Context
`Project_overview&prompt.md` (Module 8) and `rules.md` require a role-gated Admin and Operations Portal for managing users, business KYC verification, destinations/attractions, content moderation, bookings/disputes, crowd reports, official notices, wallet/prediction settlements, audit trails, and system health—while enforcing server-side authorization (`platform_admin`, `content_moderator`) and never placing `service_role` keys in client bundles.

## Decision
1. **Server-Side RBAC & Audit Trail (`20261219000001_admin_portal_rbac.sql`)**:
   - Create `public.is_platform_operator()` (`profiles.role IN ('platform_admin', 'content_moderator')`) and `public.is_platform_admin()` (`profiles.role = 'platform_admin'`).
   - Create `public.official_notices` and `public.admin_audit_logs` with strict operator RLS.
   - Implement `SECURITY DEFINER` RPCs (`admin_dashboard_summary`, `admin_update_user_role`, `admin_verify_business`, `admin_moderate_story`, `admin_resolve_dispute`, `admin_process_withdrawal`, `admin_declare_prediction_result`, `admin_publish_notice`) that verify operator permissions on PostgreSQL and write an immutable audit entry for every sensitive mutation.
2. **Flutter Web Admin Portal (`lib/features/admin/` + `lib/admin_main.dart`)**:
   - Responsive sidebar-driven Web Admin Panel accessible both via `/admin` route (role-guarded) and via dedicated web entrypoint `lib/admin_main.dart` (`flutter run -t lib/admin_main.dart -d chrome`).
   - Uses standard authenticated Supabase user JWT + RLS/RPCs (zero `service_role` secrets in client).

## Admin Wiring Remediation (2026-12-21)

- **Status:** Approved for implementation
- **Scope:** Correct admin-only route handling, preserve backend load failures as visible errors, and align destination/attraction form values with the existing database columns.
- **Acceptance criteria:**
  1. Non-operator users are redirected away from `/admin` before the panel is built.
  2. Failed admin queries are not silently converted into empty successful states.
  3. Destination circuit values are selected and persisted.
  4. Attraction opening times are persisted only when supplied in a valid `HH:mm-HH:mm` form; unsupported text is rejected rather than mis-mapped.
  5. Existing server-side RBAC/RLS and offline test fallback behavior remain unchanged.
- **Security:** No client privilege is added. The route guard is supplementary; all authorization remains enforced by Supabase RLS and RPC checks.
- **Verification plan:** Run formatting/static analysis and admin tests when Flutter tooling is available; inspect the final diff and repository status in this environment.

## Remaining Admin Safety Remediation (2026-12-21)

- **Status:** Implemented
- Removed the local-only prediction result settlement action from the admin UI until a server-side audited settlement RPC is available.
- Removed the misleading Senior Friendly attraction input because the current schema has no corresponding persisted field.
- Added confirmation dialogs for withdrawal processing and attraction deletion.
- Normalized the default attraction-hours input to the repository's strict `HH:mm-HH:mm` contract.
- **Acceptance evidence:** Admin analysis completed with no errors and `test/admin_controller_test.dart` passed; the existing Supabase `anonKey` deprecation info remains.
