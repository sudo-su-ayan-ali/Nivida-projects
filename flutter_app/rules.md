# VRLearners Project Rules

## 1. Architecture & Tech Stack
- **Frontend**: Flutter / Flutter Web (Dart SDK `^3.6.0`), `provider` for state management.
- **Backend**: Dart Modular Monolith following Clean Architecture.
- **BaaS & Database**: Supabase (PostgreSQL, Auth, Storage, Realtime) with Row Level Security (RLS).
- **AI Integration**: External LLM API routed through the Dart backend—never call LLM APIs directly from the frontend.
- **Environment Config**: Load secrets from `Credential.env` via `flutter_dotenv`; never hardcode keys or URLs in source files.
- **Credentials Reference**: All Supabase CLI usernames, passwords, personal access tokens, and API keys are stored outside the repo in `/home/user/Documents/git_repos/docs/vrlearners_credentials.lock` (never commit secrets to Git).

## 2. Multi-Tenancy & RBAC
- **Roles**: `Super Admin`, `Master Admin`, `Admin`, `Teacher`, `Student`.
- **Tenant Isolation**: Every organization is a tenant (`public.tenants`). Enforce strict tenant isolation via PostgreSQL RLS and JWT custom claims (`tenant_id`, `role_id`).
- **Onboarding**: No public self-registration for `Master Admin`. Organizations submit to `public.organization_requests`; only `Super Admin` can approve/reject and trigger provisioning.
- **Password Security**: Never store plaintext passwords. `Master Admin` accounts must be provisioned with time-limited setup links so users set their own passwords.
- **Idempotent Provisioning**: Organization approval and provisioning must handle failures safely and prevent duplicate tenant or user creation.

## 3. Learning & Assessment Rules
- **Hierarchy**: `Course → Module → Lesson → Animation` with learning `Checkpoints`.
- **AI Question Engine**: Check existing database questions first; generate via LLM only when needed, and validate all AI-generated questions before delivery.
- **Grading & Keys**: Keep assessment answer keys and grading logic strictly on the backend.

## 4. Code Quality & Verification
- Follow `analysis_options.yaml` (`flutter_lints`).
- Use `const` constructors where possible and keep widgets modular under `Project/lib/`.
- Run `flutter analyze` and `flutter test` before committing changes.
