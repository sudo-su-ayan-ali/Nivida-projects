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

## Decision
1. Create a `public.app_secrets` table in Supabase (`supabase/migrations/20261218000001_app_secrets.sql`) with Row-Level Security (RLS) enabled:
   - `SELECT` allowed for `anon` and `authenticated` roles.
   - `INSERT`, `UPDATE`, `DELETE` restricted to `service_role`.
2. Add `AppSecretsService` (`trip_planner_app/lib/core/services/app_secrets_service.dart`) to fetch and cache runtime keys from `app_secrets` via `Supabase.instance.client`.
3. Remove all hardcoded API keys from the Flutter codebase and fetch `gemini_api_key` at runtime through `AppSecretsService`.

## Consequences
- No API keys or secrets are committed to Git or bundled in Dart source code.
- Keys can be rotated in Supabase without rebuilding or redeploying the Flutter app.
