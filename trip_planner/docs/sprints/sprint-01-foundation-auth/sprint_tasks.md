# Sprint 1: Foundation & Authentication — Detailed Task Breakdown

- **Sprint Code:** `SPRINT-01`
- **Milestone Target:** `M1: Core Platform Foundation & Vernacular Shell`
- **Committed Story Points:** 48 pts (48 delivered)
- **Status:** ✅ Completed (All Tasks Delivered & Verified)
- **Primary References:** [`docs/05-frontend-flutter/`](../../05-frontend-flutter/), [`docs/06-backend-supabase/`](../../06-backend-supabase/), [`docs/07-security-privacy/`](../../07-security-privacy/)

---

## 1. Sprint Objective

Scaffold the production Flutter 3.x client application, set up initial version-controlled Supabase PostgreSQL database migrations, implement frictionless Google 1-Tap OAuth authentication with mandatory first-time pilgrim onboarding profile completion, and establish trilingual string localization (English, Hindi, Gujarati).

---

## 2. Granular Task & User Story Breakdown

### Task 1.1: Flutter Project Scaffolding & Modular Structure
- **Backlog Ref:** `TSK-06-01` / `PB-0101`
- **Story Points:** 8 pts | **Assignee:** Lead Flutter Engineer | **Status:** ✅ Complete
- **Detailed Implementation Steps:**
  1. Initialized Flutter application using `flutter create --org com.bharatyatra --platforms android,ios,web trip_planner_app`.
  2. Configured `analysis_options.yaml` with strict linting rules (`package:flutter_lints/flutter.yaml`, strict casts/inference/raw types, `avoid_print: true`, `always_declare_return_types: true`).
  3. Scaffolded feature-first directory layout:
     - `lib/core/` (errors, networking, storage, widgets).
     - `lib/features/auth/`, `lib/features/home/`, `lib/app/router/`, `lib/app/theme/`, `lib/app/localization/`.
  4. Configured initial dependencies in `pubspec.yaml`: `flutter_riverpod: ^3.4.3`, `go_router: ^18.1.2`, `supabase_flutter: ^2.18.3`, `google_sign_in: ^6.2.2`, `flutter_secure_storage: ^11.2.0`, `flutter_localizations`.
- **Exit Criteria / DoD:**
  - `flutter analyze` runs with zero warnings or errors.
  - Structure adheres to architectural specs.

---

### Task 1.2: Design Tokens & Base Theme Implementation
- **Backlog Ref:** `TSK-06-02`
- **Story Points:** 8 pts | **Assignee:** Senior Flutter UI Engineer | **Status:** ✅ Complete
- **Detailed Implementation Steps:**
  1. Implemented `AppColors` reflecting Sacred Saffron (`#D95D00`), Temple Stone (`#F7F5F0`), Peacock Teal (`#0D7C85`), Marigold (`#F59E0B`), Satvik Green (`#16A34A`), and Dark Slate (`#1C1917`).
  2. Implemented `AppTypography` with responsive scaling and vernacular font support.
  3. Constructed light and dark `ThemeData` with standardized component themes (`ElevatedButtonThemeData`, `CardThemeData`, `InputDecorationThemeData`, `YatraCustomColors` ThemeExtension).
  4. Implemented base UI wrapper widgets: `AsyncValueWidget<T>`, `AppButton` (guaranteed minimum 48x48 dp touch target), `AppScaffold`, and `YatraShimmer`.
- **Exit Criteria / DoD:**
  - Component tests pass verifying contrast ratios and touch target sizing (`test/app_theme_test.dart`).

---

### Task 1.3: Supabase Core Database Migrations & Initial Schemas
- **Backlog Ref:** `PB-0102`
- **Story Points:** 8 pts | **Assignee:** Lead Backend Engineer | **Status:** ✅ Complete
- **Detailed Implementation Steps:**
  1. Initialized local Supabase project configuration (`supabase/config.toml`).
  2. Authored baseline SQL migration `supabase/migrations/20261102000001_initial_schema.sql` and `20261103000001_google_auth_onboarding.sql`:
     - Enabled `uuid-ossp`, `postgis`, and `pgcrypto` extensions.
     - Custom enums: `user_role`, `dietary_preference`, `enquiry_status`, `booking_status`.
     - Created `profiles` table with cascade delete to `auth.users`, role enum, locale, dietary preferences, `home_city`, `has_seniors_or_children`, and `profile_completed`.
     - Created `destinations` table with PostGIS geometry and vernacular fields.
     - Created `attractions` table with `GEOGRAPHY(Point, 4326)` coordinates, darshan timings JSONB, step count, and accessibility attributes.
     - Created `businesses`, `enquiries`, `itineraries`, and `itinerary_stops` tables.
  3. Implemented automatic `updated_at` trigger functions and spatial `GIST` indexes.
  4. Implemented `handle_new_user()` trigger for automated profile generation on Google OAuth signup (pulling email, full name, and avatar URL).
- **Exit Criteria / DoD:**
  - SQL schema matches data dictionary specifications and is deployed to Supabase cloud backend.

---

### Task 1.4: Row-Level Security (RLS) Policy Suite & pgTAP Tests
- **Backlog Ref:** `PB-0102`
- **Story Points:** 6 pts | **Assignee:** Security & Database Engineer | **Status:** ✅ Complete
- **Detailed Implementation Steps:**
  1. Authored `supabase/migrations/20261102000002_rls_policies.sql` enabling RLS on all 7 tables.
  2. Implemented least-privilege security policies:
     - `profiles`: Select and update permitted only when `auth.uid() = id` or `public.is_admin() = true`.
     - `destinations` & `attractions`: Public read-only; admin write-only.
     - `businesses`: Public read for verified listings; owner edit access.
     - `enquiries`: Isolated to customer and business owner participants.
     - `itineraries`: Isolated to creator or public flag.
  3. Authored pgTAP test suite in `supabase/tests/01_rls_profiles_test.sql` asserting RLS activation and policy presence.
- **Exit Criteria / DoD:**
  - All non-public tables strictly isolated with verifiable policies.

---

### Task 1.5: Supabase Google 1-Tap OAuth & Onboarding Profile Flow
- **Backlog Ref:** `PB-0101`
- **Story Points:** 5 pts | **Assignee:** Full-Stack Auth Engineer | **Status:** ✅ Complete
- **Detailed Implementation Steps:**
  1. Implemented `AuthRepositoryImpl` with Google 1-Tap OAuth authentication via Supabase GoTrue.
  2. Implemented `GoogleLoginScreen` featuring 1-tap "Continue with Google" button conforming to Google Brand Guidelines.
  3. Built `CompleteProfileScreen` onboarding form automatically pre-filling user's Google Name & Email, while collecting mandatory contact and yatra fields:
     - 10-digit Indian Mobile Number (`+91`) for driver/emergency contact.
     - Home City / State for itinerary transit origin calculations.
     - Dietary Preference (`Satvik`, `Jain`, `Pure Veg`, `General`).
     - Senior Citizen / Children accompaniment toggle.
  4. Implemented `SecureStorageService` for encrypted session token caching.
  5. Configured GoRouter redirect guard rails (`/auth/login` ➔ `/auth/complete-profile` ➔ `/home`) ensuring new users complete profile before entering main app.
- **Exit Criteria / DoD:**
  - Complete end-to-end OAuth + profile completion flow tested; zero SMS gateway costs incurred.

---

### Task 1.6: Trilingual Localization Framework (EN, HI, GU)
- **Backlog Ref:** `PB-0501`
- **Story Points:** 5 pts | **Assignee:** Frontend Engineer | **Status:** ✅ Complete
- **Detailed Implementation Steps:**
  1. Configured `l10n.yaml` targeting `lib/app/localization/generated`.
  2. Created complete ARB translation suites:
     - `lib/app/localization/l10n/app_en.arb`
     - `lib/app/localization/l10n/app_hi.arb` (Devanagari)
     - `lib/app/localization/l10n/app_gu.arb` (Gujarati)
  3. Generated type-safe localizations using `flutter gen-l10n`.
  4. Implemented `LocaleNotifier` in Riverpod for instant dynamic locale switching at runtime.
  5. Built `LanguageSelector` widget supporting English, Hindi, and Gujarati selection.
- **Exit Criteria / DoD:**
  - Localization test suite passes (`test/localization_test.dart`).

---

### Task 1.7: GitHub Actions CI/CD Pipeline
- **Backlog Ref:** `PB-0701`
- **Story Points:** 5 pts | **Assignee:** DevOps Engineer | **Status:** ✅ Complete
- **Detailed Implementation Steps:**
  1. Created `.github/workflows/ci.yml`.
  2. Configured jobs:
     - `flutter-quality-gate`: installs dependencies, generates l10n, validates formatting (`dart format`), executes static analysis (`flutter analyze`), and runs all tests with coverage (`flutter test --coverage`).
     - `database-validation`: validates SQL migrations syntax and file structure.
- **Exit Criteria / DoD:**
  - CI workflow is committed and verified.

---

### Task 1.8: Buffer & Sprint Review
- **Points:** 3 pts | **Status:** ✅ Complete
- Verification:
  - `flutter analyze`: 0 warnings, 0 errors.
  - `flutter test`: 14 of 14 assertions passed cleanly.
  - `dart format`: 100% formatted.
