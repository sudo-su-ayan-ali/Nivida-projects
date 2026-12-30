# ShikshaHub / VRLearners — Operations & Engineering Playbook

Practical day-to-day runbook for setting up, running, testing, deploying, debugging, and maintaining ShikshaHub.

---

## 1. Prerequisites

- **Flutter SDK** (`^3.6.0` Dart constraint; on this workstation installed at `/home/user/development/flutter/bin/flutter`)
- **Supabase CLI** (`supabase`) linked to project ref `wenztueabwvnzdwzebjf`
- **Git** with SSH access to `git@github.com:sudo-su-ayan-ali/Nivida-projects.git`
- **Google Chrome / Web browser** for Flutter Web verification
- Local copy of `flutter_app/Project/Credential.env` (see [CREDENTIALS_AND_ENV.md](./CREDENTIALS_AND_ENV.md))

---

## 2. Local Development Setup

```bash
# 1. Clone repo
git clone git@github.com:sudo-su-ayan-ali/Nivida-projects.git
cd Nivida-projects/flutter_app/Project

# 2. Install Dart/Flutter dependencies
flutter pub get

# 3. Create Credential.env from the template in docs/CREDENTIALS_AND_ENV.md
#    (Populate SUPABASE_URL and SUPABASE_ANON_KEY from your secure store.)

# 4. Run on Flutter Web (accessible from localhost AND LAN IPs)
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080 --release
```

### Handling Port 8080 Already In Use (`errno = 98`)

If you see `SocketException: Failed to create server socket (OS Error: Address already in use, errno = 98)`:

```bash
# Inspect what is holding port 8080
ss -ltnp | grep :8080
# Or run on an alternate port (remember to whitelist it in Supabase Redirect URLs!)
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8081 --release
```

### OAuth Redirect Handling (Web / LAN / Ngrok)

- `buildWebOAuthRedirectUrl(Uri current)` strips query/fragment parameters (`?code=...`, `#/home`) while preserving scheme, host, port, and base path (e.g. `http://192.168.1.10:8080/`).
- Every origin + port you test Google login from (`http://localhost:8080/**`, `http://192.168.1.10:8080/**`, any ngrok URL) **must** be listed under **Supabase Dashboard -> Authentication -> URL Configuration -> Redirect URLs**.
- Google OAuth must be initiated from a running web server on the exact IP/port being redirected back to; otherwise the browser shows *"This site can't be reached"* after Google redirects to `/?code=...`.

---

## 3. Quality Gate & Verification Playbook

Run these checks before every commit:

```bash
cd flutter_app/Project

# Static analysis on changed files (or entire project)
flutter analyze

# Full unit & responsive widget test suite (baseline: 42/42 passing)
flutter test

# Production web release bundle (also runs Wasm dry run)
flutter build web --release
```

### Current Test Coverage (`test/app_smoke_test.dart` — 42 Tests)

- App landing shell & role switching (`NavigationStore`, `CourseSessionStore`)
- Checkout sheet Razorpay flow & `LoginSheet` password strength checker
- Landing header/footer & `RealtimeSyncService`
- `StudentDashboard` redesigned desktop (`1280x900`) & mobile (`390x844`) tabs + live workshop payment gate + `StudentLiveRoomScreen`
- `CoursePlayerScreen` lesson routing (Algebra vs Physics), `CheckpointQuizDialog`, `Interactive3DViewer` mobile fit (`360px`)
- Hybrid document storage routing (`PickedFileResult`), MIME/extension preservation, `DocumentPreviewDialog`, Google Drive direct download conversion
- Coordinator course detail uploads, Google Drive resource sharing, AI 3D generate & publish, student step-by-step interaction, `LiveWorkshopRoomScreen` start/record/exit, Help & Chat, redesigned desktop & mobile tabs
- Org Admin queue resolve, staff filters, batch pause/reopen, redesigned desktop & mobile tabs
- Master Admin course CRUD dialogs, coordinator login creation & `Edit Password` strength/match validation, payouts, settings validation/toggles, redesigned desktop & mobile tabs
- Super Admin `OrganizationDetailScreen`, `SettingsSection` interactive toggles/password dialog, redesigned desktop & mobile tabs

---

## 4. Supabase Operations Playbook

### Linking & Applying Migrations

```bash
cd flutter_app/Project

# Login & link (uses credentials stored outside Git)
supabase login
supabase link --project-ref wenztueabwvnzdwzebjf

# Push any new SQL migration(s) under supabase/migrations/
supabase db push

# Verify migration history
supabase migration list
```

### Deploying Edge Functions

Deploy functions individually after editing `supabase/functions/<name>/index.ts`:

```bash
cd flutter_app/Project

# Standard functions
supabase functions deploy approve-organization-request
supabase functions deploy grade-assessment
supabase functions deploy ai-question-engine
supabase functions deploy start-live-workshop
supabase functions deploy join-live-workshop
supabase functions deploy verify-razorpay-payment
supabase functions deploy manage-api-credentials

# Functions validating JWT internally via callerClient.auth.getUser()
supabase functions deploy ai-animation-engine --no-verify-jwt
supabase functions deploy manage-coordinator-account --no-verify-jwt
```

> **Note**: Both `ai-animation-engine` and `manage-coordinator-account` enforce caller auth and RBAC strictly inside the handler via `callerClient.auth.getUser()` + `public.users` role check, and are deployed with `--no-verify-jwt` to avoid gateway mismatches with ES256/updated JWT formats.

### Setting Server Secrets

```bash
# Prefer storing third-party keys encrypted in private.api_credentials via manage-api-credentials.
# For fallback / bootstrap secrets:
supabase secrets set \
  CREDENTIAL_ENCRYPTION_KEY="<strong-random-32+-char-key>" \
  GEMINI_API_KEY="<your-gemini-api-key>" \
  RAZORPAY_KEY_SECRET="<your-razorpay-key-secret>"
```

---

## 5. Git Workflow & Safety Rules

> **CRITICAL**: Never run `git add -A` or `git commit -a`.
> The parent repository has unrelated folders/build artifacts outside `flutter_app/Project/lib/`. Always stage explicit file paths!

```bash
# From anywhere, target repo root explicitly
REPO=/home/user/Documents/git_repos/Nivida-projects

# 1. Stage ONLY intended source/test/doc files
git -C "$REPO" add -- flutter_app/Project/lib/... flutter_app/Project/test/...

# 2. Verify staged file list BEFORE committing (no build/, no secrets, no .lock)
git -C "$REPO" diff --cached --name-status

# 3. Commit & push
git -C "$REPO" commit -m "Clear summary of change"
git -C "$REPO" push origin main
```

**Never commit**:
- `flutter_app/Project/build/`
- `flutter_app/Project/Credential.env` (if populated with live keys — double-check `git status` and `.gitignore`)
- `*client_secret*.json`
- `*.lock` (except `flutter_app/Project/pubspec.lock`)

---

## 6. Troubleshooting Guide (Lessons Learned)

| Symptom | Root Cause | Resolution |
| :--- | :--- | :--- |
| Google OAuth redirects to `http://192.168.1.10:8080/?code=...` -> *"Site can't be reached"* | Web server not listening on `0.0.0.0:8080`, or IP/port missing in Supabase Redirect URLs. | Run `flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080 --release` and whitelist that origin in Supabase Auth Redirect URLs. |
| Document shows "downloading" but never opens/saves | (1) Storage RLS denied legacy `/ac1/` folder paths when payment used `c1`; (2) `browser_open_web.dart` called `revokeObjectURL` immediately on detached anchor. | Ensure migration `20261230000001_fix_course_materials_download_rls.sql` is applied, pass canonical `courseTitle` in `uploadDocumentToServer`, attach `<a>` to DOM, and delay `revokeObjectURL` by 60s. |
| `LayoutBuilder does not support returning intrinsic dimensions` | `LayoutBuilder` was placed inside `IntrinsicHeight`. | Place `LayoutBuilder` **outside** `IntrinsicHeight`, or use a top accent bar (`Container(height: 4)`) instead of a side stripe with `IntrinsicHeight`. |
| `RenderFlex overflowed` on `390x844` mobile tests (often with `Ahem` wide glyphs) | Fixed `Row` containing badge/delta pills without `Flexible` or `Wrap`. | Wrap text/badges inside `Flexible` + `maxLines: 1` + `TextOverflow.ellipsis`; use `Wrap` for filter strips and button rows. |
| `tester.tap(find.text('Courses'))` fails with "multiple matching widgets" | Sidebar tab label duplicated in desktop top bar or hero mini-metric. | Keep sidebar labels unique on desktop (show `eyebrow`/`subtitle` in top bar; scope `ChoiceChip`/`NavigationBar`/`Drawer` taps in tests). |
| `setSurfaceSize(const Size(390, 844))` doesn't switch to mobile layout | Breakpoint checked `MediaQuery.of(context).size.width` instead of `LayoutBuilder`. | Use `LayoutBuilder` constraints for `< AppBreakpoints.tablet` (`768`). |
| `CheckboxListTile` / `ListTile` throws ink assertion in tests | Rendered inside `Container(color: ...)` without a `Material` ancestor. | Wrap in `Material(color: Colors.transparent, child: ...)`. |
| `pumpAndSettle()` times out on `CoursePlayerScreen` | Repeating animation controllers in the 3D viewer. | Use bounded `tester.pump(const Duration(milliseconds: 300))` in tests touching `CoursePlayerScreen`. |
| Pre-existing `file_names` lint info on `master_admin_screen .dart` | Historical space in filename. | Quote `"lib/screens/master_admin/master_admin_screen .dart"` in CLI commands; avoid renaming unless updating every import together. |

---

## 7. Production Hardening & Release Checklist

- [ ] Confirm all 12 migrations are applied on target Supabase project (`supabase migration list`).
- [ ] Confirm all 9 Edge Functions are `ACTIVE` (`supabase functions list`).
- [ ] Store **live** Gemini and Razorpay keys inside `private.api_credentials` (encrypted via `manage-api-credentials`) and rotate any dev/test keys.
- [ ] Configure Supabase Auth **Site URL** and **Redirect URLs** for production HTTPS domain only (remove LAN IPs & ngrok URLs).
- [ ] Verify Google Cloud OAuth consent screen & authorized redirect URIs match production domain + Supabase callback URL.
- [ ] Test one real end-to-end payment (Razorpay HMAC check -> `verified_payments` row -> download PDF -> join live workshop).
- [ ] Verify `Super Admin` cannot be self-registered and `Master Admin` accounts use setup links (no plaintext passwords).
- [ ] Run `flutter analyze`, `flutter test`, and `flutter build web --release` cleanly before tagging a release.
