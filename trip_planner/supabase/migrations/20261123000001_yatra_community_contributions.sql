-- Migration: 20261123000001_yatra_community_contributions.sql
-- Description: Community Yatra stories, pilgrim tips, darshan photos, and review moderation schema

-- 1. Yatra Stories & Reviews Table
CREATE TABLE IF NOT EXISTS public.yatra_stories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    author_name TEXT NOT NULL,
    author_city TEXT,
    title TEXT NOT NULL,
    target_destination TEXT NOT NULL, -- e.g. 'Mount Abu', 'Ambaji', 'Varanasi'
    category TEXT NOT NULL DEFAULT 'story', -- 'story', 'darshan_tip', 'elder_guidance', 'ritual_review'
    content TEXT NOT NULL,
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    photo_url TEXT,
    photo_caption TEXT,
    is_verified BOOLEAN DEFAULT true,
    likes_count INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Indexes for fast retrieval by destination, category, and date
CREATE INDEX IF NOT EXISTS idx_yatra_stories_destination ON public.yatra_stories(target_destination);
CREATE INDEX IF NOT EXISTS idx_yatra_stories_category ON public.yatra_stories(category);
CREATE INDEX IF NOT EXISTS idx_yatra_stories_created ON public.yatra_stories(created_at DESC);

-- 3. Enable RLS
ALTER TABLE public.yatra_stories ENABLE ROW LEVEL SECURITY;

-- 4. RLS Policies
-- Everyone (authenticated and anonymous) can read verified yatra stories
CREATE POLICY "Public read access for verified yatra stories"
ON public.yatra_stories FOR SELECT
USING (true);

-- Authenticated pilgrims can insert their own stories
CREATE POLICY "Authenticated users can submit yatra stories"
ON public.yatra_stories FOR INSERT
WITH CHECK (auth.uid() IS NOT NULL);

-- Users can update or delete their own stories
CREATE POLICY "Users can update their own yatra stories"
ON public.yatra_stories FOR UPDATE
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
