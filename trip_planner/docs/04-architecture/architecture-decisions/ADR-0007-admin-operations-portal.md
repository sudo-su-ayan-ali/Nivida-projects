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
