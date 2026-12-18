import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

function parseIsoDurationSeconds(iso: string): number {
  const match = iso.match(/^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$/);
  if (!match) return 0;
  const hours = parseInt(match[1] ?? '0', 10);
  const minutes = parseInt(match[2] ?? '0', 10);
  const seconds = parseInt(match[3] ?? '0', 10);
  return hours * 3600 + minutes * 60 + seconds;
}

function extractChannelQuery(rawInput: string): {
  forHandle?: string;
  id?: string;
} {
  const trimmed = rawInput.trim();
  if (trimmed.startsWith('UC') && !trimmed.includes('/')) {
    return { id: trimmed };
  }
  if (trimmed.startsWith('@')) {
    return { forHandle: trimmed.slice(1) };
  }
  try {
    const uri = new URL(trimmed.startsWith('http') ? trimmed : `https://${trimmed}`);
    const segments = uri.pathname.split('/').filter(Boolean);
    const handleSeg = segments.find((s) => s.startsWith('@'));
    if (handleSeg) return { forHandle: handleSeg.slice(1) };
    const chIdx = segments.indexOf('channel');
    if (chIdx !== -1 && chIdx + 1 < segments.length) {
      return { id: segments[chIdx + 1] };
    }
  } catch {
    // Fallback to handle lookup
  }
  return { forHandle: trimmed.replace(/^@/, '') };
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get('Authorization');
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: 'Missing Authorization header' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
    const youtubeApiKey = Deno.env.get('YOUTUBE_API_KEY') ?? '';

    if (!youtubeApiKey) {
      return new Response(
        JSON.stringify({
          error:
            'YOUTUBE_API_KEY is not configured in Supabase Edge Function secrets.',
        }),
        { status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const {
      data: { user },
      error: authError,
    } = await supabase.auth.getUser();

    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Unauthorized user' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const body = await req.json();
    const channelInput = String(body.channelInput ?? '').trim();
    const defaultDestination = String(body.defaultDestination ?? 'India').trim() || 'India';
    const maxResults = Math.min(Math.max(Number(body.maxResults ?? 12), 1), 25);

    if (!channelInput) {
      return new Response(
        JSON.stringify({ error: 'channelInput is required' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const query = extractChannelQuery(channelInput);
    const channelParams = new URLSearchParams({
      part: 'snippet,contentDetails',
      key: youtubeApiKey,
    });
    if (query.id) {
      channelParams.set('id', query.id);
    } else if (query.forHandle) {
      channelParams.set('forHandle', query.forHandle);
    }

    const chRes = await fetch(
      `https://www.googleapis.com/youtube/v3/channels?${channelParams.toString()}`,
    );
    const chJson = await chRes.json();
    const channel = chJson.items?.[0];
    if (!channel) {
      return new Response(
        JSON.stringify({ error: 'YouTube channel not found for the given handle or URL.' }),
        { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const uploadsPlaylistId = channel.contentDetails?.relatedPlaylists?.uploads;
    const channelId = channel.id as string;
    const channelTitle = (channel.snippet?.title as string) ?? channelInput;

    // Save or update the creator's connection
    await supabase.from('creator_social_connections').upsert(
      {
        user_id: user.id,
        platform: 'youtube',
        channel_handle: channelInput,
        channel_id: channelId,
        channel_title: channelTitle,
        default_destination: defaultDestination,
        auto_sync_enabled: true,
        last_synced_at: new Date().toISOString(),
        updated_at: new Date().toISOString(),
      },
      { onConflict: 'user_id,platform' },
    );

    if (!uploadsPlaylistId) {
      return new Response(
        JSON.stringify({
          channel: { id: channelId, title: channelTitle },
          syncedCount: 0,
          items: [],
        }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const plParams = new URLSearchParams({
      part: 'snippet',
      playlistId: uploadsPlaylistId,
      maxResults: String(maxResults),
      key: youtubeApiKey,
    });
    const plRes = await fetch(
      `https://www.googleapis.com/youtube/v3/playlistItems?${plParams.toString()}`,
    );
    const plJson = await plRes.json();
    const videoIds: string[] = (plJson.items ?? [])
      .map((item: { snippet?: { resourceId?: { videoId?: string } } }) =>
        item.snippet?.resourceId?.videoId
      )
      .filter((id: string | undefined): id is string => Boolean(id));

    if (videoIds.length === 0) {
      return new Response(
        JSON.stringify({
          channel: { id: channelId, title: channelTitle },
          syncedCount: 0,
          items: [],
        }),
        { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const vParams = new URLSearchParams({
      part: 'snippet,contentDetails',
      id: videoIds.join(','),
      key: youtubeApiKey,
    });
    const vRes = await fetch(
      `https://www.googleapis.com/youtube/v3/videos?${vParams.toString()}`,
    );
    const vJson = await vRes.json();

    const syncedItems = (vJson.items ?? []).map(
      (v: {
        id: string;
        snippet?: {
          title?: string;
          description?: string;
          publishedAt?: string;
          thumbnails?: { high?: { url?: string }; default?: { url?: string } };
        };
        contentDetails?: { duration?: string };
      }) => {
        const durationSeconds = parseIsoDurationSeconds(
          v.contentDetails?.duration ?? '',
        );
        const isShort = durationSeconds > 0 && durationSeconds <= 120;
        const videoUrl = isShort
          ? `https://www.youtube.com/shorts/${v.id}`
          : `https://www.youtube.com/watch?v=${v.id}`;
        const thumbnailUrl =
          v.snippet?.thumbnails?.high?.url ??
          v.snippet?.thumbnails?.default?.url ??
          `https://img.youtube.com/vi/${v.id}/hqdefault.jpg`;

        return {
          externalVideoId: v.id,
          title: v.snippet?.title ?? 'YouTube Yatra Video',
          description: v.snippet?.description ?? '',
          thumbnailUrl,
          videoUrl,
          durationSeconds,
          isShort,
          publishedAt: v.snippet?.publishedAt ?? new Date().toISOString(),
          channelTitle,
          defaultDestination,
        };
      },
    );

    return new Response(
      JSON.stringify({
        channel: { id: channelId, title: channelTitle },
        syncedCount: syncedItems.length,
        items: syncedItems,
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: (err as Error).message ?? 'Internal error' }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  }
});
