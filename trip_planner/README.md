# Bharat Yatra / Trip Planner

A full-stack pilgrimage & travel platform built with **Flutter 3.x** (Riverpod + GoRouter) and **Supabase** (PostgreSQL, PostGIS, Auth, RLS, Edge Functions, and `SECURITY DEFINER` RPCs).

---

## Core Features

- **Explore & Interactive Map**: PostGIS-powered discovery of pilgrimage circuits (Mount Abu, Ambaji, and pan-India), temples, ghats, live crowd density reports, and official notices.
- **Reels & Community Stories**: Short-form vertical video reels and travel stories (`yatra_community_contributions`) with admin moderation (`admin_moderate_story`).
- **Moments Tab & Creator Social Graph**: Live pilgrimage feed (`moments`) and creator following (`creator_social_connections`).
- **Polls & Prediction Markets**: Community polls (`participate_in_prediction`) powered by Yatra Wallet points and atomic admin settlement (`admin_settle_prediction`).
- **Bookings, Passes & Disputes**: Atomic slot reservation (`create_booking_reservation`), cancellation/refunds (`cancel_booking_with_refund`), and dispute resolution (`public.disputes`, `admin_resolve_dispute`).
- **Yatra Wallet, UPI Top-Ups & POS**: UPI top-ups (`credit_wallet_via_upi`), wallet/UPI QR (`bharatyatra@upi`) + Razorpay checkout, and withdrawal requests (`admin_process_withdrawal`).
- **Vendor Onboarding & KYC**: Business empanelment (`public.businesses`) with KYC document submission and admin verification (`admin_verify_business`).
- **Admin & Operations Web Panel** (`trip_planner_app/lib/admin_main.dart`): Role-gated (`platform_admin`, `content_moderator`) 10-module dashboard with interactive KPIs, `.csv` file export, and `admin_audit_logs`.

---

## Repository Structure

| Path | Description |
| :--- | :--- |
| `trip_planner_app/` | Flutter mobile & web application (`lib/features/...`, `lib/core/...`) |
| `trip_planner_app/lib/admin_main.dart` | Standalone Web entrypoint for the Admin & Operations Panel |
| `supabase/migrations/` | Version-controlled PostgreSQL/PostGIS schema, RLS, and RPCs |
| `docs/` | Architecture Decision Records (ADRs), specs, and RLS matrix |
| `rules.md` | Engineering constitution, security rules, and Definition of Done |
| `work_log_rationale.md` | Chronological engineering audit trail |

---

## Quick Start

1. **Configure Environment**: Copy `trip_planner_app/.env.example` to `trip_planner_app/.env` and set `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
2. **Run Flutter App**:
   ```bash
   cd trip_planner_app
   flutter pub get
   flutter run
   ```
3. **Run Admin Web Panel**:
   ```bash
   cd trip_planner_app
   flutter run -t lib/admin_main.dart -d chrome
   ```
4. **Analyze & Test**:
   ```bash
   cd trip_planner_app
   flutter analyze
   flutter test test/admin_controller_test.dart
   ```
