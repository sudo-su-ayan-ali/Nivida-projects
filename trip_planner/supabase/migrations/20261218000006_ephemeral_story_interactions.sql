-- Bharat Yatra: Instagram Stories Interactions (Likes & Public Comments)
-- Migration: 20261218000006_ephemeral_story_interactions.sql

ALTER TABLE public.yatra_ephemeral_stories
  ADD COLUMN IF NOT EXISTS likes_count INTEGER NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS public.yatra_ephemeral_story_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  story_id UUID NOT NULL REFERENCES public.yatra_ephemeral_stories(id) ON DELETE CASCADE,
  user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  author_name TEXT NOT NULL,
  text TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc', now())
);

CREATE INDEX IF NOT EXISTS idx_ephemeral_story_comments_story
  ON public.yatra_ephemeral_story_comments(story_id, created_at ASC);

ALTER TABLE public.yatra_ephemeral_story_comments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read ephemeral story comments" ON public.yatra_ephemeral_story_comments;
CREATE POLICY "Public read ephemeral story comments"
  ON public.yatra_ephemeral_story_comments FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Authenticated users comment on ephemeral stories" ON public.yatra_ephemeral_story_comments;
CREATE POLICY "Authenticated users comment on ephemeral stories"
  ON public.yatra_ephemeral_story_comments FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);

CREATE OR REPLACE FUNCTION public.increment_ephemeral_story_likes(p_story_id UUID)
RETURNS INTEGER AS $$
DECLARE
  v_likes INTEGER;
BEGIN
  UPDATE public.yatra_ephemeral_stories
  SET likes_count = COALESCE(likes_count, 0) + 1
  WHERE id = p_story_id
  RETURNING likes_count INTO v_likes;
  RETURN COALESCE(v_likes, 0);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

GRANT EXECUTE ON FUNCTION public.increment_ephemeral_story_likes(UUID) TO authenticated;
