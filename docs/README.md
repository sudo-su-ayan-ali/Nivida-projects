# ShikshaHub / VRLearners — Documentation Hub

Complete engineering documentation, architectural blueprint, operations playbook, and environment configuration reference for the **ShikshaHub (VRLearners)** multi-tenant educational platform.

> **Security Notice**: No live secrets, passwords, API keys, service-role keys, or OAuth client secrets are stored in this directory. Real credentials live **outside Git** in `/home/user/Documents/git_repos/docs/vrlearners_credentials.lock`, local gitignored `flutter_app/Project/Credential.env`, Google Cloud Console, Razorpay Dashboard, and Supabase Edge Function secrets.

## Documents in This Directory

| Document | Purpose |
| :--- | :--- |
| [PROJECT_BLUEPRINT.md](./PROJECT_BLUEPRINT.md) | Deep-dive system architecture, Mermaid diagrams, all 5 roles & redesigned Bento dashboards, full database schema (12 migrations), 9 Edge Functions, Realtime sync, Hybrid Server/Google Drive storage, AI 3D Interactive Lab, and end-to-end flows. |
| [OPERATIONS_PLAYBOOK.md](./OPERATIONS_PLAYBOOK.md) | Day-to-day runbook covering local setup, Flutter Web LAN serving, OAuth redirects, testing (`flutter analyze` / `flutter test`), release builds, Supabase CLI migrations & Edge Function deployment, safe Git workflow, troubleshooting real past bugs, and production hardening. |
| [CREDENTIALS_AND_ENV.md](./CREDENTIALS_AND_ENV.md) | Full inventory of environment variables, vault keys, non-secret identifiers, `Credential.env` template, Edge Function secrets, Google OAuth & Razorpay checklists, role credential provisioning matrix, and key rotation steps (**placeholders only**). |

## Related Repo Files

- Project rules & guardrails: [`flutter_app/rules.md`](../flutter_app/rules.md)
- Historical product spec: [`flutter_app/Project.md`](../flutter_app/Project.md)
- Historical work log: [`flutter_app/work_log.md`](../flutter_app/work_log.md)
- Flutter app root: [`flutter_app/Project/`](../flutter_app/Project/)
- Supabase SQL migrations: [`flutter_app/Project/supabase/migrations/`](../flutter_app/Project/supabase/migrations/)
- Supabase Edge Functions: [`flutter_app/Project/supabase/functions/`](../flutter_app/Project/supabase/functions/)
- Automated tests: [`flutter_app/Project/test/app_smoke_test.dart`](../flutter_app/Project/test/app_smoke_test.dart)

## Current Platform Baseline

- **Git repository**: `git@github.com:sudo-su-ayan-ali/Nivida-projects.git` (`main`)
- **Latest commit documented**: `5f4b6a9` (all 5 role dashboards redesigned onto the responsive Bento design system)
- **Supabase project ref**: `wenztueabwvnzdwzebjf`
- **Database migrations**: 12 SQL migrations (`20261223000001` through `20261230000001`)
- **Edge Functions**: 9 active functions + 1 shared helper (`_shared/credentials.ts`)
- **Widget & unit test suite**: 42/42 passing (`test/app_smoke_test.dart`)
- **Flutter SDK**: `^3.6.0` (with `provider`, `supabase_flutter ^2.15.0`, `fl_chart ^0.69.0`, `google_fonts ^6.2.1`, `flutter_dotenv ^6.0.1`, `file_picker ^13.6.3`)
