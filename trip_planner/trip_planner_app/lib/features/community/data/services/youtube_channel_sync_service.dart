import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SyncedYoutubeItem {
  final String externalVideoId;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String videoUrl;
  final int durationSeconds;
  final bool isShort;
  final String channelTitle;
  final String defaultDestination;

  const SyncedYoutubeItem({
    required this.externalVideoId,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.durationSeconds,
    required this.isShort,
    required this.channelTitle,
    required this.defaultDestination,
  });

  factory SyncedYoutubeItem.fromJson(Map<String, dynamic> json) {
    return SyncedYoutubeItem(
      externalVideoId: json['externalVideoId'] as String? ?? '',
      title: json['title'] as String? ?? 'YouTube Yatra Video',
      description: json['description'] as String? ?? '',
      thumbnailUrl: json['thumbnailUrl'] as String? ?? '',
      videoUrl: json['videoUrl'] as String? ?? '',
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      isShort: json['isShort'] as bool? ?? false,
      channelTitle: json['channelTitle'] as String? ?? 'YouTube Creator',
      defaultDestination: json['defaultDestination'] as String? ?? 'India',
    );
  }
}

class YoutubeChannelConnection {
  final String channelInput;
  final String? channelTitle;
  final String defaultDestination;
  final DateTime? lastSyncedAt;

  const YoutubeChannelConnection({
    required this.channelInput,
    this.channelTitle,
    this.defaultDestination = 'India',
    this.lastSyncedAt,
  });

  Map<String, dynamic> toJson() => {
        'channelInput': channelInput,
        'channelTitle': channelTitle,
        'defaultDestination': defaultDestination,
        'lastSyncedAt': lastSyncedAt?.toIso8601String(),
      };

  factory YoutubeChannelConnection.fromJson(Map<String, dynamic> json) {
    return YoutubeChannelConnection(
      channelInput: json['channelInput'] as String? ?? '',
      channelTitle: json['channelTitle'] as String?,
      defaultDestination: json['defaultDestination'] as String? ?? 'India',
      lastSyncedAt: json['lastSyncedAt'] != null
          ? DateTime.tryParse(json['lastSyncedAt'] as String)
          : null,
    );
  }
}

class YoutubeSyncResult {
  final YoutubeChannelConnection connection;
  final List<SyncedYoutubeItem> items;

  const YoutubeSyncResult({
    required this.connection,
    required this.items,
  });
}

/// Service for connecting a creator's YouTube channel and syncing Shorts &
/// long-form videos via the `sync-youtube-channel` Supabase Edge Function.
class YoutubeChannelSyncService {
  static const _legacyPrefsKey = 'youtube_connected_channel_v1';
  static String _prefsKeyFor(String userId) =>
      'youtube_connected_channel_v2_$userId';

  static Future<void> clearLocalCache({String? userId}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_legacyPrefsKey);
    if (userId != null && userId.isNotEmpty) {
      await prefs.remove(_prefsKeyFor(userId));
    }
  }

  /// Parses an ISO 8601 YouTube duration (e.g. `PT1M45S`, `PT1H2M10S`) into
  /// total seconds.
  static int parseIsoDurationSeconds(String iso) {
    final match = RegExp(r'^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$')
        .firstMatch(iso.trim());
    if (match == null) return 0;
    final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
    final seconds = int.tryParse(match.group(3) ?? '0') ?? 0;
    return hours * 3600 + minutes * 60 + seconds;
  }

  /// Extracts a normalized `@handle` or `UC...` channel ID from user input.
  static String extractChannelIdentifier(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('@')) return trimmed;
    if (trimmed.startsWith('UC') && !trimmed.contains('/')) return trimmed;
    final uri = Uri.tryParse(
      trimmed.startsWith('http') ? trimmed : 'https://$trimmed',
    );
    if (uri != null) {
      final handleSeg =
          uri.pathSegments.where((s) => s.startsWith('@')).firstOrNull;
      if (handleSeg != null) {
        return handleSeg.split(RegExp(r'\s+')).first;
      }
      final chIdx = uri.pathSegments.indexOf('channel');
      if (chIdx != -1 && chIdx + 1 < uri.pathSegments.length) {
        return uri.pathSegments[chIdx + 1];
      }
    }
    return '@${trimmed.replaceFirst('@', '')}';
  }

  Future<YoutubeChannelConnection?> loadSavedConnection({
    String? userId,
    SupabaseClient? supabaseClient,
  }) async {
    if (userId == null || userId.isEmpty) return null;

    if (supabaseClient != null) {
      try {
        final row = await supabaseClient
            .from('creator_social_connections')
            .select('channel_handle, channel_title, default_destination, last_synced_at')
            .eq('user_id', userId)
            .eq('platform', 'youtube')
            .maybeSingle();
        if (row != null) {
          final conn = YoutubeChannelConnection(
            channelInput: row['channel_handle'] as String? ?? '',
            channelTitle: row['channel_title'] as String?,
            defaultDestination: row['default_destination'] as String? ?? 'India',
            lastSyncedAt: row['last_synced_at'] != null
                ? DateTime.tryParse(row['last_synced_at'] as String)
                : null,
          );
          await _writeLocalCache(userId, conn);
          return conn;
        }
      } catch (_) {
        // Fall through to user-scoped local cache when offline.
      }
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKeyFor(userId));
    if (raw == null || raw.isEmpty) return null;
    try {
      return YoutubeChannelConnection.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeLocalCache(
    String userId,
    YoutubeChannelConnection connection,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyFor(userId), jsonEncode(connection.toJson()));
  }

  Future<void> saveConnection(
    YoutubeChannelConnection connection, {
    String? userId,
    SupabaseClient? supabaseClient,
  }) async {
    if (userId == null || userId.isEmpty) return;
    await _writeLocalCache(userId, connection);

    if (supabaseClient != null) {
      try {
        await supabaseClient.from('creator_social_connections').upsert(
          {
            'user_id': userId,
            'platform': 'youtube',
            'channel_handle': connection.channelInput,
            'channel_title': connection.channelTitle,
            'default_destination': connection.defaultDestination,
            'last_synced_at': connection.lastSyncedAt?.toIso8601String(),
          },
          onConflict: 'user_id,platform',
        );
      } catch (_) {
        // Best-effort remote sync; RLS enforces auth.uid() = user_id.
      }
    }
  }

  Future<void> disconnect({
    String? userId,
    SupabaseClient? supabaseClient,
  }) async {
    await clearLocalCache(userId: userId);
    if (supabaseClient != null && userId != null && userId.isNotEmpty) {
      try {
        await supabaseClient
            .from('creator_social_connections')
            .delete()
            .eq('user_id', userId)
            .eq('platform', 'youtube');
      } catch (_) {}
    }
  }

  Future<YoutubeSyncResult> syncChannel({
    required SupabaseClient? supabaseClient,
    required String channelInput,
    required String defaultDestination,
    String? userId,
  }) async {
    final normalized = extractChannelIdentifier(channelInput);
    if (normalized.isEmpty) {
      throw ArgumentError('Please enter a valid YouTube @handle or channel URL.');
    }
    final dest = defaultDestination.trim().isEmpty
        ? 'India'
        : defaultDestination.trim();

    if (supabaseClient != null) {
      try {
        final response = await supabaseClient.functions.invoke(
          'sync-youtube-channel',
          body: {
            'channelInput': normalized,
            'defaultDestination': dest,
            'maxResults': 12,
          },
        );

        if (response.status < 400 && response.data is Map<String, dynamic>) {
          final data = response.data as Map<String, dynamic>;
          final channelMeta = data['channel'] as Map<String, dynamic>?;
          final rawItems = (data['items'] as List<dynamic>?) ?? const [];
          final items = rawItems
              .map((e) => SyncedYoutubeItem.fromJson(e as Map<String, dynamic>))
              .toList();

          final connection = YoutubeChannelConnection(
            channelInput: normalized,
            channelTitle: channelMeta?['title'] as String? ?? normalized,
            defaultDestination: dest,
            lastSyncedAt: DateTime.now(),
          );
          await saveConnection(
            connection,
            userId: userId ?? supabaseClient.auth.currentUser?.id,
            supabaseClient: supabaseClient,
          );
          return YoutubeSyncResult(connection: connection, items: items);
        }
      } catch (_) {
        // Fall through to public YouTube RSS feed when Edge Function is not
        // deployed (404) or unavailable.
      }
    }

    return _syncViaPublicFeed(normalized, dest);
  }

  Future<YoutubeSyncResult> _syncViaPublicFeed(
    String normalized,
    String defaultDestination,
  ) async {
    String? channelId = normalized.startsWith('UC') ? normalized : null;
    String channelTitle = normalized;

    if (channelId == null) {
      final handle = normalized.startsWith('@') ? normalized : '@$normalized';
      final pageRes = await http.get(
        Uri.parse('https://www.youtube.com/$handle'),
        headers: {'User-Agent': 'Mozilla/5.0'},
      );
      if (pageRes.statusCode != 200) {
        throw StateError(
          'Could not find YouTube channel "$normalized" (HTTP ${pageRes.statusCode}).',
        );
      }
      final body = pageRes.body;
      final idMatch = RegExp(r'"externalId":"(UC[a-zA-Z0-9_-]+)"')
              .firstMatch(body) ??
          RegExp(r'"channelId":"(UC[a-zA-Z0-9_-]+)"').firstMatch(body) ??
          RegExp(r'"browseId":"(UC[a-zA-Z0-9_-]+)"').firstMatch(body) ??
          RegExp(r'channel_id=(UC[a-zA-Z0-9_-]+)').firstMatch(body);
      channelId = idMatch?.group(1);

      final titleMatch =
          RegExp(r'<meta property="og:title" content="([^"]+)"')
              .firstMatch(body);
      if (titleMatch != null && titleMatch.group(1)!.isNotEmpty) {
        channelTitle = titleMatch.group(1)!;
      }
    }

    if (channelId == null || channelId.isEmpty) {
      throw StateError('Could not resolve channel ID for "$normalized".');
    }

    final feedRes = await http.get(
      Uri.parse('https://www.youtube.com/feeds/videos.xml?channel_id=$channelId'),
    );
    if (feedRes.statusCode != 200) {
      throw StateError(
        'Failed to load YouTube channel feed (HTTP ${feedRes.statusCode}).',
      );
    }

    final xml = feedRes.body;
    final entryMatches =
        RegExp(r'<entry>([\s\S]*?)</entry>').allMatches(xml).take(12);

    final items = <SyncedYoutubeItem>[];
    for (final m in entryMatches) {
      final entry = m.group(1) ?? '';
      final videoId =
          RegExp(r'<yt:videoId>([^<]+)</yt:videoId>').firstMatch(entry)?.group(1);
      if (videoId == null || videoId.isEmpty) continue;

      final title = RegExp(r'<title>([^<]*)</title>')
              .firstMatch(entry)
              ?.group(1) ??
          'YouTube Video';
      final description =
          RegExp(r'<media:description>([\s\S]*?)</media:description>')
                  .firstMatch(entry)
                  ?.group(1) ??
              '';
      final linkHref =
          RegExp(r'<link[^>]+href="([^"]+)"').firstMatch(entry)?.group(1) ??
              'https://www.youtube.com/watch?v=$videoId';
      final isShort = linkHref.contains('/shorts/');
      final thumbnailUrl =
          RegExp(r'<media:thumbnail[^>]+url="([^"]+)"')
                  .firstMatch(entry)
                  ?.group(1) ??
              'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

      items.add(
        SyncedYoutubeItem(
          externalVideoId: videoId,
          title: title,
          description: description.trim(),
          thumbnailUrl: thumbnailUrl,
          videoUrl: isShort
              ? 'https://www.youtube.com/shorts/$videoId'
              : 'https://www.youtube.com/watch?v=$videoId',
          durationSeconds: isShort ? 60 : 180,
          isShort: isShort,
          channelTitle: channelTitle,
          defaultDestination: defaultDestination,
        ),
      );
    }

    final connection = YoutubeChannelConnection(
      channelInput: normalized,
      channelTitle: channelTitle,
      defaultDestination: defaultDestination,
      lastSyncedAt: DateTime.now(),
    );
    await saveConnection(connection);

    return YoutubeSyncResult(connection: connection, items: items);
  }
}
