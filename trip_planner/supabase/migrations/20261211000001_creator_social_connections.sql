-- Migration: Creator Social Connections & YouTube Channel Auto-Sync
-- ADR: docs/04-architecture/architecture-decisions/ADR-0002-youtube-channel-auto-sync.md

create table if not exists public.creator_social_connections (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  platform text not null check (platform in ('youtube', 'instagram')),
  channel_handle text not null,
  channel_id text,
  channel_title text,
  default_destination text not null default 'India',
  auto_sync_enabled boolean not null default true,
  last_synced_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, platform)
);

alter table public.creator_social_connections enable row level security;

create policy "Users can view their own social connections"
  on public.creator_social_connections
  for select
  using (auth.uid() = user_id);

create policy "Users can insert their own social connections"
  on public.creator_social_connections
  for insert
  with check (auth.uid() = user_id);

create policy "Users can update their own social connections"
  on public.creator_social_connections
  for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

create policy "Users can delete their own social connections"
  on public.creator_social_connections
  for delete
  using (auth.uid() = user_id);

-- Optional deduplication columns on yatra_stories for synced external videos
alter table public.yatra_stories
  add column if not exists source_platform text,
  add column if not exists external_video_id text,
  add column if not exists duration_seconds integer;

create index if not exists idx_yatra_stories_external_video
  on public.yatra_stories (source_platform, external_video_id)
  where external_video_id is not null;
