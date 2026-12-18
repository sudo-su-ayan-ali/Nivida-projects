# ADR-0006: Full Instagram & YouTube Social Creator Suite

- **Status:** Accepted
- **Date:** 2026-12-18
- **Decision Makers:** Engineering & Product

## Context
Bharat Yatra already supports public profiles, account search, following, vertical Reels, and YouTube Channel Auto-Sync. To deliver a complete Instagram + YouTube creator & community experience, we need persistent cross-account DMs, 24h ephemeral stories, saved Trip Boards, activity notifications, profile editing with avatar uploads, video playlists/chapters/watch history/watch later, official temple live stream embeds, pinned creator tips, and a floating mini-player.

## Decision
1. **Supabase Schema & Realtime (`20261218000005_instagram_youtube_features.sql`)**:
   - `yatra_direct_messages` (Realtime enabled) with sender/recipient RLS and shared-reel metadata.
   - `yatra_ephemeral_stories` (24-hour TTL + close-friends visibility).
   - `yatra_saved_collections` & `yatra_saved_items` (Trip Boards + Watch Later).
   - `yatra_notifications` (followers, likes, comments, DMs, creator uploads).
   - `yatra_watch_history`, `yatra_playlists`, `yatra_playlist_items`.
   - `yatra_stories` enhancements (`extra_media_urls` for carousels, `tags` for `#hashtags`/`@mentions`, `close_friends_only`).
   - `yatra_story_comments` enhancements (`is_pinned`, `likes_count`).
   - `avatars` public Storage bucket with per-user write RLS.
2. **Modular Flutter Features**:
   - Extend `messaging`, `social`, `community`, `discovery`, and `home` feature modules cleanly while preserving deterministic offline fallbacks where Supabase is unconfigured or offline.
