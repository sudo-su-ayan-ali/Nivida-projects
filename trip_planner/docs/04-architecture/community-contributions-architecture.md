# Yatra Community Contributions & Review Architecture

- **Status:** Approved
- **Owner:** Product Lead & Mobile Architect
- **Last Updated:** 2026-11-23
- **Related Requirements / ADRs:** [`docs/01-product/prd.md`](../../01-product/prd.md), [`docs/13-business-workflows/review-moderation.md`](../../13-business-workflows/review-moderation.md)

---

## 1. Overview

The top-left content creation action in `HomeScreen` allows yatris to contribute directly to the platform. To empower genuine community participation while upholding shrine sanctity and elder care, the `community` feature provides:
1. **Yatra Story & Review Composer (`/community/compose`)**: Write personal experiences, darshan wait times, elder care tips, and satvik/chauvihar dining notes with 1-5 star ratings.
2. **Sacred Darshan Photo Uploader (`/community/upload-photo`)**: Upload architectural or landscape photographs of sacred sites with captions and darshan context, including quick-pick sample presets for key shrines.
3. **Community Feed Screen (`/community`)**: Destination-based and category-based browsing with like interactions.
4. **Backend Schema & Offline Fallback**: Supabase table `yatra_stories` with RLS policies, mirrored locally in `SharedPreferences` for offline-first reliability.

---

## 2. Relational Schema & Security

- **Database Table**: `public.yatra_stories`
- **Security Policy**:
  - `SELECT`: Public access for verified community stories.
  - `INSERT`: Authenticated pilgrims (`auth.uid() IS NOT NULL`).
  - `UPDATE / DELETE`: Only by the story author (`auth.uid() = user_id`).
