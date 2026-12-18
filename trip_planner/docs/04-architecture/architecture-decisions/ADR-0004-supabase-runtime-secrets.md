# ADR-0004: Runtime Secrets & API Key Storage in Supabase

- **Status:** Accepted
- **Date:** 2026-12-18
- **Decision Makers:** Engineering & Security

## Context
Previously, the Gemini API key (`gemini_api_key`) was hardcoded in three Flutter repository files:
- `trip_planner_app/lib/features/discovery/data/repositories/discovery_repository_impl.dart`
- `trip_planner_app/lib/features/innovations/data/repositories/innovations_repository_impl.dart`
- `trip_planner_app/lib/features/planner/data/repositories/planner_repository_impl.dart`

This violated `rules.md` Rule 3 (zero hardcoded secrets in client bundles) and triggered GitHub Push Protection (`GH013`).

## Decision (Updated for Full Server-Side Proxy)
1. **Locked-Down `public.app_secrets` Table**:
   - `20261218000001_app_secrets.sql` creates `public.app_secrets` with RLS enabled.
   - `20261218000002_lock_down_app_secrets.sql` drops client `SELECT` policies so only `service_role` (Edge Functions) can read secrets.
2. **Server-Side `gemini-proxy` Edge Function** (`supabase/functions/gemini-proxy/index.ts`):
   - Reads `GEMINI_API_KEY` from server-side Edge Function secrets (with `service_role` fallback to `public.app_secrets`) and proxies `generateContent` requests to Gemini.
3. **Flutter Client Integration** (`trip_planner_app/lib/core/services/gemini_proxy_service.dart`):
   - Routes `discovery_repository_impl.dart`, `innovations_repository_impl.dart`, and `planner_repository_impl.dart` through `GeminiProxyService.generateContent(...)` via `supabase.functions.invoke('gemini-proxy')`.

## Consequences
- Zero API keys or secrets are committed to Git, bundled in Dart code, or sent to client network traffic.
- Keys can be rotated in Supabase Edge Function secrets or `public.app_secrets` without rebuilding the Flutter app.
