# ADR-0005: Public Social Persistence (Stories, Reels, Profiles, Follows & DMs)

- **Status:** Accepted
- **Date:** 2026-12-18
- **Decision Makers:** Engineering & Product

## Context
Previously, `CommunityRepositoryImpl.createStory()` sent a non-UUID string ID (`story-<timestamp>`) and omitted `user_id` and media columns (`media_type`, `video_url`, `reel_audio_title`, `attraction_id`), causing Supabase `yatra_stories` inserts to fail silently and fall back to local `SharedPreferences` only. As a result, YouTube-synced videos and Instagram/reel links were not visible across accounts.

## Decision
1. **Schema & RLS (`supabase/migrations/20261218000004_public_social_persistence.sql`)**:
   - Ensure `yatra_stories` includes `media_type`, `video_url`, `reel_audio_title`, `attraction_id`, and `views_count`.
   - Add `bio` to `public.profiles` and a public `SELECT` policy so users can search accounts and view public creator profiles.
   - Add `public.user_follows`, `public.yatra_story_comments`, and `public.yatra_direct_messages` with strict RLS.
2. **Cross-Account Persistence**:
   - `CommunityRepositoryImpl` inserts stories with `user_id = auth.uid()` and lets Postgres generate UUIDs, returning the persisted row so all accounts see uploaded reels, YouTube syncs, and posts.
3. **Instagram-Style Social Graph**:
   - Add `AccountSearchScreen` (search by `@username` or name) and `PublicProfileScreen` (follower/following counts, Follow/Unfollow, Message, and 3-column persistent media grid), accessible from Moments creator headers, Messages, and Profile.
