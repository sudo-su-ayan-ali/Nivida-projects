# ShikshaHub / VRLearners — Credentials & Environment Reference

> **SECURITY WARNING**: This file contains **NO secret values** — only variable names, non-secret project identifiers, storage locations, templates, and rotation instructions.
>
> **Where real credentials live (outside Git)**:
> - `/home/user/Documents/git_repos/docs/vrlearners_credentials.lock` (referenced in `flutter_app/rules.md`)
> - Local `flutter_app/Project/Credential.env` (public client config only)
> - Local gitignored Google OAuth JSON (`flutter_app/*client_secret*.json`)
> - Supabase Dashboard -> Project Settings / Edge Function Secrets
> - `private.api_credentials` table in PostgreSQL (AES/pgcrypto encrypted)
> - Google Cloud Console & Razorpay Dashboard

---

## 1. Non-Secret Project Identifiers

| Identifier | Value | Notes |
| :--- | :--- | :--- |
| **Git Remote (`origin`)** | `git@github.com:sudo-su-ayan-ali/Nivida-projects.git` | Default branch: `main` |
| **Supabase Project Ref** | `wenztueabwvnzdwzebjf` | Linked via `supabase link --project-ref wenztueabwvnzdwzebjf` |
| **Storage Bucket** | `course-materials` | Private bucket (`public = false`, server limit `20971520` bytes / 20 MB; client routes `> 10 MB` to Google Drive) |
| **Realtime Channel** | `vrlearners-live-sync` | Subscribes to 17 `public` tables |
| **Client Env Asset** | `flutter_app/Project/Credential.env` | Bundled via `pubspec.yaml` (`assets:`) and loaded with `flutter_dotenv` |

---

## 2. Frontend Client Environment (`Credential.env`)

Create `flutter_app/Project/Credential.env` locally using the keys below. **Never place service-role keys, Gemini secrets, or Razorpay secret keys here** — `Credential.env` is bundled into the Flutter Web client!

```dotenv
# Required by lib/main.dart
SUPABASE_URL=https://<PROJECT_REF>.supabase.co
SUPABASE_ANON_KEY=<YOUR_SUPABASE_PUBLISHABLE_ANON_KEY>

# Optional client-side config (commented out by default in local setup)
# RAZORPAY_KEY_ID=<YOUR_RAZORPAY_PUBLIC_KEY_ID>
# PORT=8080
# ENVIRONMENT=development
```

> **Rule**: Only public/publishable client keys (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, public `RAZORPAY_KEY_ID`) belong in `Credential.env`. All private secrets belong strictly on the backend.

---

## 3. Supabase Edge Function Secrets (`Deno.env`)

Supabase injects the first three automatically into every Edge Function runtime; custom secrets are configured with `supabase secrets set`.

| Env Var Name | Auto / Manual | Used By | Purpose |
| :--- | :--- | :--- | :--- |
| `SUPABASE_URL` | Auto-injected | All 9 functions | Project API base URL. |
| `SUPABASE_ANON_KEY` | Auto-injected | All 9 functions | Instantiates `callerClient` to verify user JWT via `auth.getUser()`. |
| `SUPABASE_SERVICE_ROLE_KEY` | Auto-injected | All 9 functions | Server-only admin client bypassing RLS after strict RBAC verification. |
| `CREDENTIAL_ENCRYPTION_KEY` | Manual secret | `manage-api-credentials`, `_shared/credentials.ts` | Symmetric passphrase passed to `pgcrypto` RPCs (`private.upsert_api_credential` / `private.get_api_credential`). |
| `GEMINI_API_KEY` | Manual fallback (prefer Vault) | `ai-animation-engine`, `ai-question-engine` | Fallback when `"gemini"` row is absent in `private.api_credentials`. |
| `RAZORPAY_KEY_SECRET` | Manual fallback (prefer Vault) | `verify-razorpay-payment` | Fallback HMAC-SHA256 verification secret when `"razorpay"` row is absent in `private.api_credentials`. |

### Encrypted API Credential Vault (`private.api_credentials`)

Dynamic third-party credentials are resolved via `resolveApiCredential(adminClient, provider, tenantId, envSecretName)`:

1. Queries `private.get_api_credential(p_provider, p_tenant_id, p_encryption_key)` (checks tenant-scoped override, then platform-wide record).
2. If unseeded, falls back to `Deno.env.get(envSecretName)`.
3. Admins (`super_admin`, `master_admin`) save/rotate vault entries via the **`manage-api-credentials`** Edge Function:

| Vault `provider` Key | Stored Fields | Consumers |
| :--- | :--- | :--- |
| `"gemini"` | `secret` (Gemini API key) | `ai-animation-engine`, `ai-question-engine` |
| `"razorpay"` | `public_key` (Key ID), `secret` (Key Secret) | `verify-razorpay-payment`, `public.get_public_gateway_config()` |

---

## 4. Role & Account Credential Provisioning Matrix

| Role | How Account Is Created | Who Controls Password / Access | Plaintext Stored? |
| :--- | :--- | :--- | :--- |
| **`super_admin`** | Bootstrapped manually in Supabase Auth + `public.users` | Platform Owner via Supabase Dashboard / Settings `Change Password` | Never |
| **`master_admin`** | Auto-provisioned by `approve-organization-request` after `Super Admin` approval (no public self-signup) | Time-limited setup link so the owner sets their own password | Never |
| **`admin`** | Provisioned by `master_admin` / `super_admin` | Auth user password / reset flow | Never |
| **`teacher` (Coordinator)** | Created by `master_admin` via `InviteCoordinatorSheet` -> `manage-coordinator-account` (`action: "create"`) | `master_admin` can update password anytime via `Edit Password` (`action: "update_password"`); Gmail invite draft intentionally omits the password | Never |
| **`student`** | Self-signup (`LoginSheet` with `PasswordStrengthChecker`) or Google OAuth | Student (via Auth / Google) | Never |

### Password Policy

- Client (`PasswordStrengthChecker`) and Edge Function (`manage-coordinator-account`) both enforce strong coordinator passwords:
  - Minimum **8 characters**
  - At least 1 uppercase letter (`A-Z`)
  - At least 1 lowercase letter (`a-z`)
  - At least 1 digit (`0-9`)
  - At least 1 special character (`!@#$%^&*(),.?":{}|<>_-+=[]\/~` `)

---

## 5. Google OAuth Checklist

1. Store downloaded Google OAuth JSON matching `*client_secret*.json` strictly outside Git (already ignored by `flutter_app/.gitignore`).
2. In **Google Cloud Console -> APIs & Services -> Credentials**:
   - Add **Authorized JavaScript origins** (e.g. `http://localhost:8080`, `https://<your-prod-domain>`).
   - Add **Authorized redirect URI**: `https://wenztueabwvnzdwzebjf.supabase.co/auth/v1/callback`.
3. In **Supabase Dashboard -> Authentication -> Providers -> Google**:
   - Paste Client ID and Client Secret from Google Cloud Console.
4. In **Supabase Dashboard -> Authentication -> URL Configuration**:
   - Set **Site URL** to your active web origin.
   - Whitelist every dev/LAN/staging/prod redirect URL (e.g. `http://localhost:8080/**`, `http://192.168.1.10:8080/**`, `https://<prod-domain>/**`).

---

## 6. Razorpay Payment Checklist

- **Test Mode**: Use test `RAZORPAY_KEY_ID` (`rzp_test_...`) and test `RAZORPAY_KEY_SECRET` stored via `manage-api-credentials` (`provider: "razorpay"`).
- **Live Mode**: Swap to live keys in `private.api_credentials` and verify HMAC-SHA256 checking inside `verify-razorpay-payment` succeeds for real orders.
- **Safety note**: When `RAZORPAY_KEY_SECRET` is not configured in dev/test, `verify-razorpay-payment` permits simulated `pay_...` IDs for testing. **Always populate a real secret in production** so signature validation is strictly enforced.

---

## 7. Secret Rotation & Incident Response

1. **Supabase keys compromised**: Rotate anon/service-role keys in Supabase Dashboard -> update local `Credential.env` & `/home/user/Documents/git_repos/docs/vrlearners_credentials.lock` -> rebuild & redeploy Flutter Web bundle.
2. **Gemini / Razorpay key compromised**: Revoke key in provider dashboard -> generate replacement -> call `manage-api-credentials` (and/or `supabase secrets set`) -> confirm Edge Functions pick up the new value immediately.
3. **Google OAuth secret compromised**: Rotate in Google Cloud Console -> update Supabase Google Auth provider -> delete old local `*client_secret*.json`.
4. **Coordinator credential leak**: Master Admin opens `Coordinators` -> clicks **Edit Password** on the coordinator's card -> sets a new strong password (calls `manage-coordinator-account` immediately).
5. **Accidental Git commit of a secret**: Immediately revoke/rotate the exposed key (treat it as compromised even after force-pushing), remove it from history, and verify `.gitignore` covers the path.
