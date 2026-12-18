-- Bharat Yatra: Public Social Persistence (Stories/Reels, Public Profiles, Follows, Comments, DMs)
-- Migration: 20261218000004_public_social_persistence.sql

-- 1. Ensure yatra_stories supports full reel/video/social metadata
ALTER TABLE public.yatra_stories
  ADD COLUMN IF NOT EXISTS attraction_id TEXT,
  ADD COLUMN IF NOT EXISTS media_type TEXT NOT NULL DEFAULT 'photo',
  ADD COLUMN IF NOT EXISTS video_url TEXT,
  ADD COLUMN IF NOT EXISTS reel_audio_title TEXT,
  ADD COLUMN IF NOT EXISTS views_count INTEGER NOT NULL DEFAULT 0;

CREATE INDEX IF NOT EXISTS idx_yatra_stories_user_id ON public.yatra_stories(user_id);
CREATE INDEX IF NOT EXISTS idx_yatra_stories_media_type ON public.yatra_stories(media_type);

-- 2. Public profile bio & public read access for account search / creator profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS bio TEXT;

DROP POLICY IF EXISTS "Public read access for creator profiles" ON public.profiles;
CREATE POLICY "Public read access for creator profiles"
  ON public.profiles FOR SELECT
  TO anon, authenticated
  USING (true);

-- 3. Persistent Followers / Following graph
CREATE TABLE IF NOT EXISTS public.user_follows (
  follower_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  following_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now()),
  PRIMARY KEY (follower_id, following_id),
  CONSTRAINT no_self_follow CHECK (follower_id <> following_id)
);

ALTER TABLE public.user_follows ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read access for user_follows" ON public.user_follows;
CREATE POLICY "Public read access for user_follows"
  ON public.user_follows FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Users can follow others" ON public.user_follows;
CREATE POLICY "Users can follow others"
  ON public.user_follows FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = follower_id);

DROP POLICY IF EXISTS "Users can unfollow others" ON public.user_follows;
CREATE POLICY "Users can unfollow others"
  ON public.user_follows FOR DELETE
  TO authenticated
  USING (auth.uid() = follower_id);

-- 4. Persistent Story/Reel Comments
CREATE TABLE IF NOT EXISTS public.yatra_story_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  story_id UUID NOT NULL REFERENCES public.yatra_stories(id) ON DELETE CASCADE,
  user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  author_name TEXT NOT NULL,
  text TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_yatra_story_comments_story ON public.yatra_story_comments(story_id, created_at ASC);

ALTER TABLE public.yatra_story_comments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read access for story comments" ON public.yatra_story_comments;
CREATE POLICY "Public read access for story comments"
  ON public.yatra_story_comments FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Authenticated users can comment" ON public.yatra_story_comments;
CREATE POLICY "Authenticated users can comment"
  ON public.yatra_story_comments FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

-- 5. Atomic like increment RPC so any authenticated user can like any public story
CREATE OR REPLACE FUNCTION public.increment_story_likes(p_story_id UUID)
RETURNS INTEGER AS $$
DECLARE
  v_likes INTEGER;
BEGIN
  UPDATE public.yatra_stories
  SET likes_count = COALESCE(likes_count, 0) + 1
  WHERE id = p_story_id
  RETURNING likes_count INTO v_likes;
  RETURN COALESCE(v_likes, 0);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.increment_story_likes(UUID) TO authenticated;
