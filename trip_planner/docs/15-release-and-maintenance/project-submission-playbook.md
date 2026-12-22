# Bharat Yatra / Trip Planner — Project Submission Playbook

> **Purpose:** Complete submission guide, architecture summary, environment setup, migration log, and verification checklist for releasing or handing over the **Bharat Yatra / Trip Planner** platform.

---

## 1. Repository & Architecture Overview

| Component | Path | Purpose |
| :--- | :--- | :--- |
| **Engineering Constitution** | [`rules.md`](../../rules.md) | Mandatory lifecycle, security, testing, and Definition of Done (DoD) rules. |
| **Audit & Decision Log** | [`work_log_rationale.md`](../../work_log_rationale.md) | Chronological log of all features, fixes, migrations, and test evidence. |
| **Flutter App (Mobile & Web)** | [`trip_planner_app/`](../../trip_planner_app/) | Feature-first Flutter 3.x client (`lib/features/...`, `lib/core/...`) using Riverpod & GoRouter. |
| **Admin Web Entrypoint** | [`trip_planner_app/lib/admin_main.dart`](../../trip_planner_app/lib/admin_main.dart) | Standalone role-gated Admin & Operations Portal (`platform_admin`, `content_moderator`). |
| **Supabase Backend** | [`supabase/migrations/`](../../supabase/migrations/) | Version-controlled PostgreSQL/PostGIS schema, RLS policies, and `SECURITY DEFINER` RPCs. |
| **Documentation** | [`docs/`](../README.md) | ADRs (`04-architecture/`), RLS matrix (`06-backend-supabase/`), security (`07-security-privacy/`), testing (`10-quality-and-testing/`). |

---

## 2. API & Supabase Setup

- **Supabase Project:** `trip_planner_app` (Ref: `yiqmlpzmkujjytomxkme`, Region: `eu-central-1`).
- **Role-Based Access Control (RBAC):**
  - Roles in `public.profiles.role`: `traveller`, `pilgrim`, `business_owner`, `content_moderator`, `platform_admin`.
  - Admin Panel access requires `platform_admin` or `content_moderator` (enforced server-side via `is_platform_operator()` and `is_platform_admin()`).
- **Key RPCs:**
  - **Admin:** `admin_dashboard_summary`, `admin_update_user_role`, `admin_verify_business`, `admin_moderate_story`, `admin_resolve_dispute`, `admin_process_withdrawal`, `admin_publish_notice`, `admin_settle_prediction`.
  - **Booking & Wallet:** `create_booking_reservation`, `cancel_booking_with_refund`, `credit_wallet_via_upi`, `debit_wallet_points`, `participate_in_prediction`.

---

## 3. Environment Variables

Configure `trip_planner_app/.env` from [`trip_planner_app/.env.example`](../../trip_planner_app/.env.example) before building:

- `SUPABASE_URL` — Project API URL (`https://yiqmlpzmkujjytomxkme.supabase.co`).
- `SUPABASE_ANON_KEY` — Public anonymous key (safe for client bundles with RLS enabled).
- **Security Rule:** Never commit `.env`, `service_role` keys, or admin passwords to the repository.

---

## 4. Database Migration Log

All schema changes are tracked in `supabase/migrations/`:

1. `20261102000001_initial_schema.sql` — Core tables (`profiles`, `destinations`, `attractions`, `businesses`, etc.).
2. `20261102000002_rls_policies.sql` — Base Row-Level Security policies.
3. `20261103000001_google_auth_onboarding.sql` — Auth & onboarding triggers.
4. `20261104000001_discovery_postgis.sql` — PostGIS geospatial discovery.
5. `20261106000001_merchant_kyc_crowd.sql` — Merchant KYC & crowd reporting.
6. `20261107000001_bookings_payments_disputes.sql` — Bookings, Razorpay payments, and disputes.
7. `20261123000001_yatra_community_contributions.sql` — Community stories & contributions.
8. `20261211000001_creator_social_connections.sql` — Creator social graph.
9. `20261217000001_moments_predictions_wallet.sql` — Moments, prediction polls, UPI top-ups & withdrawals.
10. `20261218000001_app_secrets.sql` & `20261218000002_lock_down_app_secrets.sql` — Locked-down app secrets.
11. `20261219000001_admin_portal_rbac.sql`, `20261219000002_admin_enhancements.sql`, `20261219000003_fix_admin_rpcs_and_columns.sql` — Admin Portal RBAC, audit logs, and RPCs.
12. `20261221000001_add_destinations_circuit.sql` — Added `destinations.circuit` column & index.
13. `20261221000002_admin_settle_prediction.sql` — Added `admin_settle_prediction` RPC.

---

## 5. Verification & Test Commands

Run these before final submission:

```bash
cd trip_planner_app
flutter analyze
flutter test test/admin_controller_test.dart
```

For Admin Web build:
```bash
flutter build web -t lib/admin_main.dart
```

---

## 6. Pre-Submission Checklist

- [x] `flutter analyze` passes with 0 errors.
- [x] `flutter test` passes without regressions.
- [x] All Supabase migrations applied and verified on target project.
- [x] No `.env` secrets, `service_role` keys, or plaintext passwords committed.
- [x] [`work_log_rationale.md`](../../work_log_rationale.md) updated with final verification evidence.

---

## 7. Detailed End-to-End Workflows (Travellers, Merchants & Admins)

### 7.1 Traveller / Pilgrim Workflow
1. **Authentication & Onboarding**:
   - Users sign in via Supabase Auth (Email/Password or Google Sign-In) and receive a `traveller` (or `pilgrim`) role in `public.profiles`.
2. **Discovery, Map & Crowd Intelligence**:
   - Browse active destinations (e.g., Mount Abu, Ambaji) and attractions on the interactive PostGIS-backed map.
   - View live temple/ghat crowd reports and official notices published by admins.
3. **Service Booking & POS Checkout**:
   - Select a hotel, guide, or local service from the Services / Merchant directory.
   - Choose service date, time slot, guest count, and special requests (`BookingCheckoutScreen`).
   - **Reservation Hold**: Calls `create_booking_reservation` RPC (for live Supabase businesses) to lock capacity atomically.
   - **Payment (POS)**:
     - **Yatra Wallet**: Deducts points (`1 pt = ₹1`) via `debit_wallet_points`.
     - **UPI / Card / Netbanking**: Displays the UPI QR Code (`bharatyatra@upi`) and Razorpay order/verification flow, then calls `confirmBookingWithPayment` to mark the booking `confirmed` in `public.bookings`.
4. **My Bookings, Passes & Disputes**:
   - View all real Supabase bookings and passes in **My Bookings & Passes**.
   - Cancel bookings (`cancel_booking_with_refund`) or file a dispute (`submitDispute` → `public.disputes`) if an issue occurs.
5. **Wallet, UPI Top-Ups, Predictions & Withdrawals**:
   - Top up Yatra Wallet points via UPI (`credit_wallet_via_upi` → `public.yatra_upi_topups`).
   - Participate in prediction/poll markets (`participate_in_prediction`).
   - Submit withdrawal requests (`public.yatra_withdrawal_requests`).

---

### 7.2 Merchant / Vendor Workflow
1. **Business Registration (Empanelment)**:
   - Vendors register their business (`registerBusiness` in `MerchantRepositoryImpl`) with name, category, phone, operating town, address, description, and base rate.
   - The app resolves the matching `destinations.id` UUID from `public.destinations` and inserts the record into `public.businesses` with `is_verified = false` and `kyc_status = 'pending'`.
2. **KYC Document Submission**:
   - Vendors upload their KYC document type and URL (`submitKycDocument`), updating `kyc_document_type`, `kyc_document_url`, and `kyc_status = 'pending'` in `public.businesses`.
3. **Admin Verification Sync**:
   - Once an admin approves the business in the Admin Panel (`admin_verify_business`), `is_verified` becomes `true` and `kyc_status` becomes `'verified'`, making the business live for traveller bookings and enquiries (`public.enquiries`).
4. **Settlement**:
   - Confirmed bookings and wallet/UPI settlements are tracked per business, and payouts/withdrawals are processed by `platform_admin` operators.

---

### 7.3 Admin & Operations Portal Workflow (`lib/admin_main.dart`)
1. **Access Control**:
   - Operators sign in via Supabase Auth. Access is gated server-side by `is_platform_operator()` (`platform_admin` or `content_moderator` in `public.profiles`).
2. **Overview Dashboard**:
   - Displays 12 live KPI cards from `admin_dashboard_summary` RPC (Total Users, Businesses, Pending KYC, Destinations, Attractions, Stories & Reels, Total Bookings, Open Disputes, Pending Withdrawals, UPI Top-Ups, Active Polls, Active Notices) plus a System Health Snapshot. Clicking any KPI card navigates directly to its management tab.
3. **Operational Tabs**:
   - **Users & Roles**: Search users and update roles via `admin_update_user_role`.
   - **Businesses & KYC**: Filter pending/verified businesses, inspect KYC documents, and Approve/Reject via `admin_verify_business`.
   - **Destinations CMS**: View and create active destinations (`circuit`, `state`, `description_en`).
   - **Content Moderation**: Review and moderate community stories/reels via `admin_moderate_story`.
   - **Bookings & Disputes**: Monitor all `public.bookings` and resolve open `public.disputes` via `admin_resolve_dispute`.
   - **Wallet, UPI & Settlement**: Inspect `yatra_upi_topups`, approve/reject `yatra_withdrawal_requests` via `admin_process_withdrawal`, and settle prediction markets via `admin_settle_prediction`.
   - **Official Notices**: Publish temple/travel advisories via `admin_publish_notice`.
   - **Audit Logs & CSV Export**: Every admin action is recorded in `public.admin_audit_logs`. All major tabs support one-click `.csv` file download + clipboard copy.

### 7.4 Core App Features Breakdown (In-Depth)

- **Explore Section & Interactive Pilgrimage Map**:
  - Powered by PostgreSQL + PostGIS (`public.destinations`, `public.attractions`, `20261104000001_discovery_postgis.sql`).
  - Travellers can browse curated pilgrimage circuits (e.g., Mount Abu, Ambaji, and pan-India circuits), filter by state or category, inspect temple/ghat coordinates, view darshan timings, and check live crowd density reports alongside official trust/temple notices (`public.official_notices`).
  - Integrated with the Services / Merchant directory so travellers can jump directly from a destination to verified hotels, guides, and local transport.

- **Reels & Community Stories**:
  - Short-form vertical video reels and travel stories (`yatra_community_contributions`) where travellers and creators share darshan highlights, route tips, and temple experiences.
  - Supports in-app playback, likes/engagement, and reporting.
  - Every submission can be reviewed by `platform_admin` or `content_moderator` operators in the Admin Panel's **Content Moderation** tab via `admin_moderate_story`, ensuring community guidelines and authentic pilgrimage information.

- **Moments Tab & Creator Social Graph**:
  - A dedicated social feed for sharing live pilgrimage moments, photos, and trip updates (`20261217000001_moments_predictions_wallet.sql`).
  - Travellers can follow creators and fellow pilgrims (`creator_social_connections`, `20261211000001_creator_social_connections.sql`), discover trending circuits, and build a community-driven travel log.

- **Polls & Prediction Markets**:
  - Interactive community polls (`public.prediction_markets`) where users stake Yatra Wallet points on pilgrimage/travel outcomes (`participate_in_prediction` RPC).
  - Admins can settle active markets atomically from the Admin Panel (`admin_settle_prediction` RPC), recording the winning option, settlement timestamp, and audit trail in `public.admin_audit_logs`.

- **Bookings, Passes & Disputes**:
  - Travellers book hotels, darshan passes, and local services through `BookingCheckoutScreen`, which locks slot capacity atomically via `create_booking_reservation` (for live Supabase businesses) and confirms payment via `confirmBookingWithPayment`.
  - **My Bookings & Passes** (`my_bookings_screen.dart`) displays all real Supabase reservations, supports cancellations with refund logic (`cancel_booking_with_refund`), and lets users file disputes (`public.disputes`), which are adjudicated by admins via `admin_resolve_dispute`.

- **Yatra Wallet, UPI Top-Ups & POS**:
  - Users top up Yatra Wallet points (`1 pt = ₹1`) via UPI (`credit_wallet_via_upi` → `public.yatra_upi_topups`).
  - At checkout (POS), users can pay with **Yatra Wallet** (`debit_wallet_points`) or **UPI / Card / Netbanking** (displaying the `bharatyatra@upi` QR code and Razorpay order/verification flow).
  - Merchants and users can request withdrawals (`public.yatra_withdrawal_requests`), which `platform_admin` operators approve or reject via `admin_process_withdrawal`.

- **Vendor Onboarding & KYC**:
  - Service providers register their business (`registerBusiness` in `MerchantRepositoryImpl`) with category, operating town, contact, and pricing. The app resolves the matching `destinations.id` UUID and inserts into `public.businesses` (`kyc_status = 'pending'`).
  - Vendors upload KYC documents (`submitKycDocument`), and admins verify/reject them in the Admin Panel's **Businesses & KYC** tab (`admin_verify_business`), syncing verification status back to the app.

---

## 8. Admin Accounts

| ID | Username | Email | Role | Password |
| :--- | :--- | :--- | :--- | :--- |
| `24ca7f3c-8063-4e39-ab15-10c35706d59f` | `admin_yatra` | `admin@bharatyatra.app` | `platform_admin` | `AdminYatra@2026` |
| `2dab1811-f654-4ff8-93af-794597d4dec4` | — | `admin2@bharatyatra.app` | `platform_admin` | `acn58wWFSgPi2WH5Ew` |
