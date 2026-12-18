-- Bharat Yatra: Full Instagram & YouTube Social Creator Suite
-- Migration: 20261218000005_instagram_youtube_features.sql

-- 1. Profiles: Close Friends & self-update policy
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS close_friends_ids UUID[] NOT NULL DEFAULT '{}';

DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
CREATE POLICY "Users can update own profile"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- 2. Story enhancements: Multi-photo Carousels, Hashtags/Mentions, Close Friends
ALTER TABLE public.yatra_stories
  ADD COLUMN IF NOT EXISTS extra_media_urls TEXT[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS tags TEXT[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS close_friends_only BOOLEAN NOT NULL DEFAULT false;

-- 3. Comment enhancements: Pinned Creator Tips & Comment Likes
ALTER TABLE public.yatra_story_comments
  ADD COLUMN IF NOT EXISTS is_pinned BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS likes_count INTEGER NOT NULL DEFAULT 0;

DROP POLICY IF EXISTS "Story owners can pin comments" ON public.yatra_story_comments;
CREATE POLICY "Story owners can pin comments"
  ON public.yatra_story_comments FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.yatra_stories s
      WHERE s.id = story_id AND s.user_id = auth.uid()
    )
  );

-- 4. Real-Time Cross-Account Direct Messages
CREATE TABLE IF NOT EXISTS public.yatra_direct_messages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  recipient_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  text TEXT NOT NULL,
  reply_to_text TEXT,
  reaction TEXT,
  shared_story_id UUID REFERENCES public.yatra_stories(id) ON DELETE SET NULL,
  shared_title TEXT,
  shared_media_url TEXT,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_yatra_dm_pair ON public.yatra_direct_messages(sender_id, recipient_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_yatra_dm_recipient ON public.yatra_direct_messages(recipient_id, is_read);

ALTER TABLE public.yatra_direct_messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "DM participants can read" ON public.yatra_direct_messages;
CREATE POLICY "DM participants can read"
  ON public.yatra_direct_messages FOR SELECT
  TO authenticated
  USING (auth.uid() = sender_id OR auth.uid() = recipient_id);

DROP POLICY IF EXISTS "DM sender can insert" ON public.yatra_direct_messages;
CREATE POLICY "DM sender can insert"
  ON public.yatra_direct_messages FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = sender_id);

DROP POLICY IF EXISTS "DM participants can update reaction or read" ON public.yatra_direct_messages;
CREATE POLICY "DM participants can update reaction or read"
  ON public.yatra_direct_messages FOR UPDATE
  TO authenticated
  USING (auth.uid() = sender_id OR auth.uid() = recipient_id);

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.yatra_direct_messages;
EXCEPTION WHEN duplicate_object THEN
  NULL;
END $$;

-- 5. 24-Hour Ephemeral Yatra Stories
CREATE TABLE IF NOT EXISTS public.yatra_ephemeral_stories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  author_name TEXT NOT NULL,
  author_avatar_url TEXT,
  media_url TEXT NOT NULL,
  caption TEXT,
  destination TEXT,
  close_friends_only BOOLEAN NOT NULL DEFAULT false,
  expires_at TIMESTAMPTZ NOT NULL DEFAULT (timezone('utc', now()) + interval '24 hours'),
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_ephemeral_stories_active ON public.yatra_ephemeral_stories(expires_at DESC);

ALTER TABLE public.yatra_ephemeral_stories ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Active ephemeral stories read" ON public.yatra_ephemeral_stories;
CREATE POLICY "Active ephemeral stories read"
  ON public.yatra_ephemeral_stories FOR SELECT
  TO anon, authenticated
  USING (
    expires_at > timezone('utc', now())
    AND (
      close_friends_only = false
      OR auth.uid() = user_id
      OR EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = user_id AND auth.uid() = ANY(p.close_friends_ids)
      )
    )
  );

DROP POLICY IF EXISTS "Users can post ephemeral stories" ON public.yatra_ephemeral_stories;
CREATE POLICY "Users can post ephemeral stories"
  ON public.yatra_ephemeral_stories FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete own ephemeral stories" ON public.yatra_ephemeral_stories;
CREATE POLICY "Users can delete own ephemeral stories"
  ON public.yatra_ephemeral_stories FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- 6. Saved Collections / Trip Boards
CREATE TABLE IF NOT EXISTS public.yatra_saved_collections (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.yatra_saved_collections ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own collections" ON public.yatra_saved_collections;
CREATE POLICY "Users manage own collections"
  ON public.yatra_saved_collections FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.yatra_saved_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  collection_id UUID REFERENCES public.yatra_saved_collections(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  item_type TEXT NOT NULL DEFAULT 'reel', -- 'reel', 'vlog', 'place'
  item_ref_id TEXT NOT NULL,
  title TEXT NOT NULL,
  subtitle TEXT,
  thumbnail_url TEXT,
  media_url TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  UNIQUE (user_id, item_ref_id)
);

ALTER TABLE public.yatra_saved_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own saved items" ON public.yatra_saved_items;
CREATE POLICY "Users manage own saved items"
  ON public.yatra_saved_items FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 7. Activity & Notifications
CREATE TABLE IF NOT EXISTS public.yatra_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  actor_name TEXT NOT NULL,
  type TEXT NOT NULL DEFAULT 'like', -- 'follow', 'like', 'comment', 'dm', 'upload'
  title TEXT NOT NULL,
  body TEXT,
  target_id TEXT,
  is_read BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_yatra_notifications_user ON public.yatra_notifications(user_id, created_at DESC);

ALTER TABLE public.yatra_notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read own notifications" ON public.yatra_notifications;
CREATE POLICY "Users read own notifications"
  ON public.yatra_notifications FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Authenticated users create notifications" ON public.yatra_notifications;
CREATE POLICY "Authenticated users create notifications"
  ON public.yatra_notifications FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "Users mark own notifications read" ON public.yatra_notifications;
CREATE POLICY "Users mark own notifications read"
  ON public.yatra_notifications FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id);

-- 8. YouTube Watch History & Watch Later
CREATE TABLE IF NOT EXISTS public.yatra_watch_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  vlog_id TEXT NOT NULL,
  title TEXT NOT NULL,
  creator_name TEXT NOT NULL,
  destination_name TEXT,
  thumbnail_url TEXT,
  youtube_url TEXT NOT NULL,
  progress_seconds INTEGER NOT NULL DEFAULT 0,
  duration_seconds INTEGER NOT NULL DEFAULT 0,
  watch_later BOOLEAN NOT NULL DEFAULT false,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  UNIQUE (user_id, vlog_id)
);

ALTER TABLE public.yatra_watch_history ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users manage own watch history" ON public.yatra_watch_history;
CREATE POLICY "Users manage own watch history"
  ON public.yatra_watch_history FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- 9. Multi-Day Yatra Playlists
CREATE TABLE IF NOT EXISTS public.yatra_playlists (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  description TEXT,
  circuit TEXT,
  is_public BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.yatra_playlists ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read playlists" ON public.yatra_playlists;
CREATE POLICY "Public read playlists"
  ON public.yatra_playlists FOR SELECT
  TO anon, authenticated
  USING (is_public = true OR auth.uid() = user_id);

DROP POLICY IF EXISTS "Users manage own playlists" ON public.yatra_playlists;
CREATE POLICY "Users manage own playlists"
  ON public.yatra_playlists FOR ALL
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE TABLE IF NOT EXISTS public.yatra_playlist_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  playlist_id UUID NOT NULL REFERENCES public.yatra_playlists(id) ON DELETE CASCADE,
  position INTEGER NOT NULL DEFAULT 0,
  vlog_id TEXT NOT NULL,
  title TEXT NOT NULL,
  creator_name TEXT NOT NULL,
  thumbnail_url TEXT,
  youtube_url TEXT NOT NULL,
  duration TEXT DEFAULT '10:00',
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

ALTER TABLE public.yatra_playlist_items ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read playlist items" ON public.yatra_playlist_items;
CREATE POLICY "Public read playlist items"
  ON public.yatra_playlist_items FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Playlist owners manage items" ON public.yatra_playlist_items;
CREATE POLICY "Playlist owners manage items"
  ON public.yatra_playlist_items FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.yatra_playlists p
      WHERE p.id = playlist_id AND p.user_id = auth.uid()
    )
  );

-- 10. Storage Bucket for Profile Avatars
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Public read avatars" ON storage.objects;
CREATE POLICY "Public read avatars"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'avatars');

DROP POLICY IF EXISTS "Users upload own avatar" ON storage.objects;
CREATE POLICY "Users upload own avatar"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

DROP POLICY IF EXISTS "Users update own avatar" ON storage.objects;
CREATE POLICY "Users update own avatar"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );
