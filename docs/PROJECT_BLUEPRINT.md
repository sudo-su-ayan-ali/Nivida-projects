# ShikshaHub / VRLearners — Deep Project Blueprint

This blueprint documents the full architecture, data model, backend services, UI modules, security boundaries, and end-to-end runtime flows of the **ShikshaHub (VRLearners)** multi-tenant LMS platform.

---

## 1. Platform Summary & Tech Stack

| Layer | Technology / Package | Purpose |
| :--- | :--- | :--- |
| **Client UI** | Flutter & Flutter Web (Dart SDK `^3.6.0`) | Single responsive codebase supporting desktop (`>= 768px`) and mobile (`< 768px`) viewports. |
| **State Management** | `provider ^6.1.2` (`ChangeNotifierProvider`, `ChangeNotifierProxyProvider2`) | Manages `NavigationStore`, `EnrollmentStore`, `CourseSessionStore`, and `RealtimeSyncService`. |
| **Charts & Visuals** | `fl_chart ^0.69.0`, custom `CustomPainter` (`Interactive3DViewer`, `DonutBreakdownCard`) | Revenue bar charts, donut breakdowns, interactive 3D step-by-step diagrams with pinch-to-zoom. |
| **Typography & Theme** | `google_fonts ^6.2.1` (`Plus Jakarta Sans`), `AppTheme` | Unified Bento aesthetic (`navy #0F172A`, `cream #FDFBF7`, `creamDark #F5F0E8`, `periwinkle`, `lavender`, pastel category pairs). |
| **Backend / BaaS** | Supabase (PostgreSQL, Auth, Storage, Realtime, Edge Functions) | Strict multi-tenant isolation with Row Level Security (RLS), JWT custom claims, encrypted credential vault, and Deno Edge Functions. |
| **Payments** | Razorpay Checkout (web bridge) + `verify-razorpay-payment` Edge Function | HMAC-SHA256 server-side signature verification and `verified_payments` ledger gating live rooms & downloads. |
| **AI Services** | Google Gemini API (invoked **only** inside Edge Functions) | Generates validated assessment questions (`ai-question-engine`) and interactive 3D JSON models (`ai-animation-engine`). |
| **File Handling** | `file_picker ^13.6.3`, private Supabase Storage bucket `course-materials`, Google Drive URLs | Small documents (`<= 10 MB`) upload to server; videos, photos, and files `> 10 MB` use Google Drive links. |
| **Config & Secrets** | `flutter_dotenv ^6.0.1` (`Credential.env`), `private.api_credentials` (`pgcrypto`) | Frontend loads only public client config (`SUPABASE_URL`, `SUPABASE_ANON_KEY`); server secrets live in Deno env or encrypted vault. |

---

## 2. High-Level Architecture Diagram

```mermaid
flowchart TD
    subgraph Client["Flutter / Flutter Web Client (Project/lib)"]
        UI["5 Role Dashboards + Landing + Course Player"]
        State["Provider Stores: Navigation, Enrollment, CourseSession, RealtimeSync"]
        Repos["Repositories: Persistence, PlatformFeatures, Assessment, Lms, ApiConfig"]
        Web["Platform Bridges: Browser Open, Document Embed, Live RTC, Razorpay, Screen Recorder"]
    end

    subgraph Supabase["Supabase Platform (wenztueabwvnzdwzebjf)"]
        Auth["Supabase Auth + Google OAuth + custom_access_token_hook"]
        DB["PostgreSQL + Strict RLS (12 Migrations)"]
        RT["Realtime Postgres Changes (17 Tables)"]
        Storage["Private Storage Bucket: course-materials (20 MB limit)"]
        Vault["private.api_credentials (pgcrypto AES encrypted)"]
        EF["9 Deno Edge Functions"]
    end

    subgraph External["External Services"]
        Gemini["Google Gemini API"]
        Razorpay["Razorpay Payment Gateway"]
        GDrive["Google Drive (Videos, Photos, Large PDFs)"]
    end

    UI --> State
    UI --> Repos
    UI --> Web
    Repos --> Auth
    Repos --> DB
    Repos --> Storage
    Repos --> EF
    State --> RT
    RT --> DB
    EF --> DB
    EF --> Vault
    EF --> Auth
    EF --> Gemini
    EF --> Razorpay
    UI --> GDrive
```

---

## 3. Repository & Source Directory Blueprint

```text
Nivida-projects/
├── docs/                                         # Git-tracked engineering docs (NO secrets)
│   ├── README.md
│   ├── PROJECT_BLUEPRINT.md
│   ├── OPERATIONS_PLAYBOOK.md
│   └── CREDENTIALS_AND_ENV.md
└── flutter_app/
    ├── rules.md                                  # Architecture, RBAC, security & QA rules
    ├── Project.md                                # Original product specification
    ├── work_log.md                               # Historical work log
    ├── .gitignore                                # Blocks *client_secret*.json, *.lock, build/
    └── Project/
        ├── pubspec.yaml                          # Dart SDK ^3.6.0 & dependencies
        ├── Credential.env                        # Local client env (gitignored / never commit real keys)
        ├── lib/
        │   ├── main.dart                         # App bootstrap, dotenv, Supabase init, MultiProvider
        │   ├── theme/app_theme.dart              # Colors, categoryColors(), light ThemeData
        │   ├── data/mock_data.dart               # Seed/fallback models, formatINR(), formatCompact()
        │   ├── models/ai_3d_model.dart           # 3D model spec, steps, nodes, preset enum
        │   ├── state/
        │   │   ├── navigation_state.dart         # Active role/route store (Landing, 5 dashboards)
        │   │   ├── enrollment_state.dart         # Enrolled courses & live refreshEnrollments()
        │   │   ├── course_sesssion_store.dart    # Active CoursePlayer / Checkout state
        │   │   └── course_filter.dart            # Landing catalog filtering
        │   ├── services/
        │   │   ├── persistence_repository.dart   # Primary sync/CRUD, Storage upload/download, Drive utils, coordinator accounts
        │   │   ├── platform_features_repository.dart # Live workshops publish/join Edge Function client
        │   │   ├── realtime_sync_service.dart    # Subscribes to 17 public tables via vrlearners-live-sync
        │   │   ├── lms_repository.dart           # Course -> Module -> Lesson -> Animation hierarchy
        │   │   ├── assessment_repository.dart    # Backend grading Edge Function client
        │   │   └── api_config_repository.dart    # Public gateway config lookup
        │   ├── utils/                            # Conditional web/stub bridges
        │   │   ├── browser_open*.dart            # Safe Blob download / 60s delayed revokeObjectURL
        │   │   ├── document_embed*.dart          # Inline PDF iframe Blob preview on Web
        │   │   ├── file_picker_helper.dart       # Hybrid routing (kMaxServerDocumentBytes = 10 MB)
        │   │   ├── live_rtc_*.dart               # Live workshop WebRTC bridge
        │   │   ├── razorpay_checkout*.dart       # Razorpay Checkout web bridge
        │   │   └── screen_recorder_*.dart        # Workshop screen recording bridge
        │   ├── widgets/
        │   │   ├── document_preview_dialog.dart  # In-app preview (PDF, text, image, Drive)
        │   │   ├── interactive_3d_viewer.dart    # Responsive 3D canvas + pinch-to-zoom + steps
        │   │   ├── responsive.dart               # AppBreakpoints (tablet = 768, dashboardMax, formMax)
        │   │   └── shared_widgets.dart           # StatCard, ProgressMeter, NotificationBell, etc.
        │   └── screens/
        │       ├── landing/                      # Public landing page, catalog, Org registration, Checkout
        │       ├── Register screen/              # LoginSheet, Email/OTP views, PasswordStrengthChecker
        │       ├── student/                      # Redesigned Bento StudentDashboard + CoursePlayer + LiveRoom
        │       ├── coordinator/                  # Redesigned Bento CoordinatorScreen + Ai3dStudioCard + LiveWorkshopRoom
        │       ├── admin/                        # Redesigned Bento AdminScreen
        │       ├── master_admin/                 # Redesigned Bento MasterAdminScreen + InviteCoordinatorSheet
        │       └── super_admin/                  # Redesigned Bento SuperAdminScreen + OrgDetailScreen
        ├── supabase/
        │   ├── migrations/                       # 12 ordered SQL migrations
        │   └── functions/                        # 9 Deno Edge Functions + _shared/credentials.ts
        └── test/
            └── app_smoke_test.dart               # 42 unit & responsive widget tests
```

---

## 4. Multi-Tenancy, Roles & Redesigned Dashboards

Every organization is a row in `public.tenants`. Custom JWT claims (`tenant_id`, `role_id` / role name) injected by `public.custom_access_token_hook` drive RLS policies across PostgreSQL tables and Storage objects.

### Responsive Shell Standard (All 5 Role Dashboards)

All five role dashboards now share the same unified Bento architecture:
- Breakpoints driven by **`LayoutBuilder`** (not `MediaQuery`), switching cleanly at `AppBreakpoints.tablet` (`768px`) so widget surface resizing and real phones behave identically.
- **Desktop (`>= 768px`)**: Collapsible midnight-navy sidebar built with **`Column`** (never `ListView` so main scroll container stays predictable), brand crest, role/org badge card with emerald live indicator, live count badges, and a slim top bar displaying contextual `eyebrow` + `subtitle` (avoiding duplicating sidebar label text) plus `NotificationBell`.
- **Mobile (`< 768px`)**: Compact `AppBar`, full `Drawer` containing all sections, and a spacious bottom `NavigationBar` (4–5 destinations; secondary tabs like Help sit in the Drawer + AppBar quick button).
- **Overflow Safety**: Metric deltas and pill badges use `Flexible` + `maxLines: 1` + `TextOverflow.ellipsis`; filter/action toolbars use `Wrap`; `LayoutBuilder` always wraps `IntrinsicHeight` (never the reverse).

### Role-by-Role Capability Matrix

| Role (`roles.name`) | Entry Screen | Tabs / Sections | Primary Responsibilities |
| :--- | :--- | :--- | :--- |
| **`super_admin`** | `SuperAdminScreen` | Dashboard, Master Admins, Analytics, Approvals, Settings | Platform governance, reviews `organization_requests` (approve/reject + provisioning via Edge Function), multi-tenant revenue charts, platform security & config. |
| **`master_admin`** | `MasterAdminScreen` | Dashboard, Courses, Coordinators, Analytics, Settings, Help | Organization owner: course catalog CRUD, provisions coordinator logins & edits coordinator passwords (`manage-coordinator-account`), processes coordinator payouts, revenue/expense donut analytics, tenant profile & Bhashini/alert preferences. |
| **`admin`** | `AdminScreen` | Overview, Coordinators & Staff, Courses & Batches, Operations | Day-to-day operations: resolves `admin_operations_queue` tasks, updates coordinator availability (`Active`/`On Leave`/`Suspended`), pauses/reopens batch enrollment. |
| **`teacher`** (Coordinator) | `CoordinatorScreen` | Dashboard, Courses (+ Course Detail Studio), Students, Payout, Live Workshop, Help & Chat | Uploads small documents (`<= 10 MB`) to Server & videos/photos/large PDFs via Google Drive links, edits course content (syncs to students), generates & publishes interactive 3D models (`Ai3dStudioCard`), manages test series & question bank, monitors student progress & sends reminders, schedules/starts live workshops, reviews salary history, uses persistent support chat. |
| **`student`** | `StudentDashboard` | Overview, My Courses, 3D Lab, Resources, Live & Tests | Browses & enrolls via Razorpay Checkout, watches lessons (`CoursePlayerScreen`), interacts step-by-step with published 3D models, previews/downloads Server documents & Drive media, takes checkpoint quizzes (graded server-side), joins payment-gated live workshops. |

> **Note on file naming**: `lib/screens/master_admin/master_admin_screen .dart` intentionally retains a historical space before `.dart` so existing imports remain stable. Always quote this path in shell commands.

---

## 5. Database Schema (12 Migrations)

Migrations reside in `flutter_app/Project/supabase/migrations/` and run in chronological order:

| Migration | Tables / Functions Created or Altered |
| :--- | :--- |
| `20261223000001_phase2_multi_tenancy_rbac.sql` | `tenants`, `roles`, `permissions`, `role_permissions`, `users`, `organization_requests`; helpers `set_updated_at()`, `custom_access_token_hook()`, `current_user_role()`, `current_tenant_id()`. |
| `20261223000002_phase3_lms_schema.sql` | `courses`, `modules`, `lessons`, `course_enrollments`, `animations`, `scenes`, `animation_configurations`, `checkpoints`, `learning_sessions`, `learning_events`. |
| `20261223000003_phase4_5_6_ai_assessment_analytics.sql` | `questions`, `question_options`, `assessments`, assessment attempt/answer tables, `module_progress`, `course_progress`, `analytics_events`. |
| `20261223000004_phase7_8_9_features_saas_ai.sql` | `assignments`, `notifications`, `subscription_plans`, `tenant_subscriptions`, `usage_metrics`, `adaptive_learning_profiles`. |
| `20261225000001_encrypted_api_credentials.sql` | `private.api_credentials` (`pgcrypto` encrypted); RPCs `private.upsert_api_credential()`, `private.get_api_credential()`, `public.get_public_gateway_config()`. |
| `20261225000002_live_workshops_student_visibility.sql` | RLS policy allowing students to view live workshops. |
| `20261225000003_live_workshops_payments_notifications.sql` | `public.verified_payments`; trigger function `public.handle_new_auth_user()`. |
| `20261225000004_fix_rls_helper_recursion.sql` | Hardens `current_user_role()` and `current_tenant_id()` to eliminate recursive RLS evaluation. |
| `20261225000005_full_persistence_and_resources.sql` | `platform_courses`, `course_materials`, `student_course_progress`, `test_series_items`, `coordinator_records`, `admin_operations_queue`, `tenant_settings`, `coordinator_help_messages`; RPCs `increment_material_download(p_material_id)` and `notify_course_students(...)`. |
| `20261229000001_ai_3d_animations.sql` | `public.ai_animated_models` (stores coordinator-generated & published interactive 3D JSON models). |
| `20261229000002_course_materials_storage.sql` | Adds `storage_path`, `mime_type`, `size_bytes` to `course_materials`; `storage_path`, `course_title` to `test_series_items`; creates private bucket **`course-materials`** (20 MB server ceiling) + staff/student Storage RLS. |
| `20261230000001_fix_course_materials_download_rls.sql` | Adds `SECURITY DEFINER` function `public.can_read_course_material_object(p_object_name)` so paid students can download objects even when legacy uploads used `ac1` folder keys while `course_materials`/`verified_payments` use canonical `c1`. |

### Realtime Synchronization

`RealtimeSyncService` (`lib/services/realtime_sync_service.dart`) opens channel `vrlearners-live-sync` and listens for `PostgresChangeEvent.all` on **17 public tables**:

`courses`, `platform_courses`, `course_materials`, `ai_animated_models`, `student_course_progress`, `test_series_items`, `coordinator_records`, `admin_operations_queue`, `tenant_settings`, `coordinator_help_messages`, `course_enrollments`, `verified_payments`, `live_workshops`, `notifications`, `organization_requests`, `assignments`, `student_progress`.

Whenever `course_enrollments` or `verified_payments` changes, it also invokes `EnrollmentStore.refreshEnrollments()`.

---

## 6. Supabase Edge Functions (9 Active)

All functions sit in `flutter_app/Project/supabase/functions/` and share `_shared/credentials.ts` (`resolveApiCredential`) which queries `private.api_credentials` first and falls back to `Deno.env`.

| Function | Caller Roles | External Secrets / Vault | Purpose |
| :--- | :--- | :--- | :--- |
| `approve-organization-request` | `super_admin` | Supabase service role | Reviews pending `organization_requests`, creates `tenants` row idempotently, provisions `master_admin` with setup link. |
| `manage-coordinator-account` | `master_admin`, `super_admin` | Supabase service role | `action: "create"` creates Auth user + `public.users` (`teacher` role) + `coordinator_records` with strong-password check; `action: "update_password"` updates Auth password securely. |
| `manage-api-credentials` | `super_admin`, `master_admin` | `CREDENTIAL_ENCRYPTION_KEY` | Encrypts and stores provider keys (`gemini`, `razorpay`, etc.) in `private.api_credentials`. |
| `ai-animation-engine` | `teacher`, `admin`, `master_admin`, `super_admin` | Vault `"gemini"` / `GEMINI_API_KEY` | Calls Gemini to generate structured interactive 3D JSON specs (`electromagnetic_induction`, `electromagnetism`, `mechanics`, `atomic`, `custom_3d`). |
| `ai-question-engine` | `teacher`, `admin`, `master_admin`, `super_admin` | Vault `"gemini"` / `GEMINI_API_KEY` | Checks existing DB questions first; generates & validates LLM questions only when needed. |
| `grade-assessment` | Authenticated student | Supabase service role | Grades answers strictly server-side so answer keys never reach the client. |
| `verify-razorpay-payment` | Authenticated student | Vault `"razorpay"` / `RAZORPAY_KEY_SECRET` | Verifies HMAC-SHA256 signature (`order_id|payment_id`) and inserts into `public.verified_payments`. |
| `start-live-workshop` | `teacher` / admin roles | Supabase service role | Publishes/updates live workshop session state and meeting URL. |
| `join-live-workshop` | Enrolled/paid student | Supabase service role | Checks `verified_payments` server-side before returning meeting access URL. |

---

## 7. Key End-to-End Flows

### A. Organization Onboarding & Coordinator Provisioning

```mermaid
sequenceDiagram
    participant Org as Applicant Organization
    participant SA as Super Admin
    participant EF1 as approve-organization-request
    participant MA as Master Admin
    participant EF2 as manage-coordinator-account
    participant Co as Coordinator (Teacher)

    Org->>DB: Submit form -> public.organization_requests
    SA->>EF1: Approve request (idempotent)
    EF1->>DB: Insert tenants + provision master_admin auth/setup link
    MA->>EF2: Add Coordinator & Login (name, email, strong password)
    EF2->>Auth: Create Auth user (teacher role + tenant_id)
    EF2->>DB: Insert public.users + coordinator_records
    MA-->>Co: Optional Gmail draft (no password included in URL)
    MA->>EF2: Edit Password (action: update_password)
```

### B. Hybrid Document Storage & Student Download

1. Coordinator picks a file via `pickMaterialFromDevice(materialType)` in `file_picker_helper.dart`:
   - If **video / photo** (`png`, `jpg`, `mp4`, etc.) or **`> 10 MB`** (`kMaxServerDocumentBytes = 10 * 1024 * 1024`): routes to `_ShareDriveLinkDialog` and saves normalized Google Drive `externalUrl`.
   - If **small document (`<= 10 MB`)** with non-empty bytes: uploads binary to private bucket **`course-materials`** via `PersistenceRepository.uploadDocumentToServer(courseCode, courseTitle, fileName, bytes, mimeType)`, normalizing folder names to canonical course IDs (`c1`, `c2`, ...).
   - If upload fails (`storagePath == null`), UI aborts and shows `PersistenceRepository.lastUploadError` (no ghost material records).
2. Student accesses the material from `CoursePlayerScreen` or `StudentDashboard` (`Resources` tab):
   - **View**: opens `DocumentPreviewDialog` (inline PDF iframe Blob on Web, `SelectableText` for `.txt`/`.md`/`.csv`/`.json`, zoomable image viewer, or Drive open/download card).
   - **Download**: calls `PersistenceRepository.accessMaterial(m, download: true)`. Server objects pass Storage RLS via `can_read_course_material_object(name)` and trigger browser anchor download with a **60-second delayed `revokeObjectURL`**. Google Drive links transform via `toDriveDirectDownloadUrl()` (`/file/d/<id>/view` -> `https://drive.google.com/uc?export=download&id=<id>`).

### C. AI 3D Interactive Lab Flow

1. Coordinator opens Course Detail Studio -> `Ai3dStudioCard`, enters a topic prompt (e.g., *"Electromagnetic induction with magnet and coil"*).
2. App calls `ai-animation-engine` Edge Function (or built-in deterministic physics simulation fallback when offline/in tests).
3. Coordinator previews the interactive model and clicks **Publish to Students** -> persists to `public.ai_animated_models`.
4. Students open the course's **3D Lab** tab (or Student Dashboard **3D Lab** tab) -> `Interactive3DViewer` renders adaptively on desktop and narrow mobile screens (`< 520px`, clamped labels, 2-finger pinch-to-zoom, step-by-step controls).

### D. Payment Verification & Live Workshops

1. Student clicks Enroll / Join on a locked course or workshop -> `CheckoutSheet` launches Razorpay Checkout.
2. Client calls `verify-razorpay-payment` with `razorpay_payment_id`, `razorpay_order_id`, and `razorpay_signature`.
3. Server computes HMAC-SHA256 using Vault `"razorpay"` / `RAZORPAY_KEY_SECRET` and inserts into `public.verified_payments`.
4. `join-live-workshop` and `can_read_course_material_object()` both verify `verified_payments.status = 'verified'` on the backend before granting access.

---

## 8. Architectural Guardrails (From `rules.md`)

1. **Never** call LLM APIs directly from Flutter client code — always route through Supabase Edge Functions.
2. **Never** commit plaintext passwords, service-role keys, OAuth client secrets (`*client_secret*.json`), or `.lock` files.
3. **Never** store plaintext coordinator or master-admin passwords in Postgres tables or Gmail compose links.
4. Keep grading logic and assessment answer keys strictly server-side (`grade-assessment`).
5. Always maintain `tenant_id` isolation and RLS enforcement for every new table and Storage bucket.
6. Run `flutter analyze` and `flutter test` before every commit.
