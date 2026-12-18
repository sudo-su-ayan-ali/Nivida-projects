# ADR-0002: Creator YouTube Channel Auto-Sync (Zero-Storage Media Fetch)

- **Status:** Accepted
- **Date:** 2026-12-11
- **Authors:** Bharat Yatra Engineering Team

## Context

Travel creators and pilgrimage pages already publish Shorts and long-form vlogs on YouTube. Re-uploading video files to Bharat Yatra creates friction for creators and unnecessary media storage/bandwidth costs.

## Decision

1. **Zero-Storage Metadata Sync**: Store only the creator's channel connection (`creator_social_connections`) and video metadata/links (`yatra_stories`) in Supabase—never store or re-host video files.
2. **Server-Side Proxy (`sync-youtube-channel` Edge Function)**:
   - `YOUTUBE_API_KEY` is stored strictly in Supabase Edge Function secrets, never in the Flutter client bundle.
   - The Edge Function validates the user's Supabase JWT, fetches recent uploads via YouTube Data API v3 (`channels.list`, `playlistItems.list`, `videos.list`), parses ISO 8601 durations, and routes:
     - `duration <= 120s` -> YouTube Shorts URL (`/shorts/<id>`) -> **Moments** tab.
     - `duration > 120s` -> Standard YouTube URL (`/watch?v=<id>`) -> **Explore** tab.
3. **Row-Level Security (RLS)**:
   - `creator_social_connections` enforces `auth.uid() = user_id` for all `SELECT`, `INSERT`, `UPDATE`, and `DELETE` operations.

## Consequences

- **Positive**: Creators connect once and their YouTube Shorts and long-form vlogs appear in-app automatically in the right tabs; zero video hosting cost.
- **Negative / Trade-offs**: Requires `YOUTUBE_API_KEY` configured in Supabase Edge Function secrets for live API sync.
- **Phase 2 Path**: Instagram Creator/Business OAuth sync will reuse `creator_social_connections` (`platform = 'instagram'`) once Meta App Review is completed.
