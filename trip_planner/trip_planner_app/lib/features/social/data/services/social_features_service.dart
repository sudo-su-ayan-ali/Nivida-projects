import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EphemeralStoryComment {
  final String id;
  final String storyId;
  final String authorName;
  final String text;
  final DateTime createdAt;

  const EphemeralStoryComment({
    required this.id,
    required this.storyId,
    required this.authorName,
    required this.text,
    required this.createdAt,
  });

  factory EphemeralStoryComment.fromJson(Map<String, dynamic> json) {
    return EphemeralStoryComment(
      id: json['id'] as String? ?? '',
      storyId: json['story_id'] as String? ?? '',
      authorName: json['author_name'] as String? ?? 'Yatri',
      text: json['text'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class EphemeralStoryItem {
  final String id;
  final String userId;
  final String authorName;
  final String? authorAvatarUrl;
  final String mediaUrl;
  final String? caption;
  final String? destination;
  final bool closeFriendsOnly;
  final int likesCount;
  final DateTime createdAt;

  const EphemeralStoryItem({
    required this.id,
    required this.userId,
    required this.authorName,
    this.authorAvatarUrl,
    required this.mediaUrl,
    this.caption,
    this.destination,
    this.closeFriendsOnly = false,
    this.likesCount = 0,
    required this.createdAt,
  });

  factory EphemeralStoryItem.fromJson(Map<String, dynamic> json) {
    return EphemeralStoryItem(
      id: json['id'] as String,
      userId: json['user_id'] as String? ?? '',
      authorName: json['author_name'] as String? ?? 'Yatri',
      authorAvatarUrl: json['author_avatar_url'] as String?,
      mediaUrl: json['media_url'] as String? ?? '',
      caption: json['caption'] as String?,
      destination: json['destination'] as String?,
      closeFriendsOnly: (json['close_friends_only'] as bool?) ?? false,
      likesCount: (json['likes_count'] as int?) ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class SavedCollection {
  final String id;
  final String name;
  final DateTime createdAt;

  const SavedCollection({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  factory SavedCollection.fromJson(Map<String, dynamic> json) {
    return SavedCollection(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Trip Board',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class SavedItem {
  final String id;
  final String? collectionId;
  final String itemType;
  final String itemRefId;
  final String title;
  final String? subtitle;
  final String? thumbnailUrl;
  final String? mediaUrl;

  const SavedItem({
    required this.id,
    this.collectionId,
    required this.itemType,
    required this.itemRefId,
    required this.title,
    this.subtitle,
    this.thumbnailUrl,
    this.mediaUrl,
  });

  factory SavedItem.fromJson(Map<String, dynamic> json) {
    return SavedItem(
      id: json['id'] as String,
      collectionId: json['collection_id'] as String?,
      itemType: json['item_type'] as String? ?? 'reel',
      itemRefId: json['item_ref_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String?,
      mediaUrl: json['media_url'] as String?,
    );
  }
}

class YatraNotificationItem {
  final String id;
  final String actorName;
  final String type;
  final String title;
  final String? body;
  final String? targetId;
  final bool isRead;
  final DateTime createdAt;

  const YatraNotificationItem({
    required this.id,
    required this.actorName,
    required this.type,
    required this.title,
    this.body,
    this.targetId,
    this.isRead = false,
    required this.createdAt,
  });

  factory YatraNotificationItem.fromJson(Map<String, dynamic> json) {
    return YatraNotificationItem(
      id: json['id'] as String,
      actorName: json['actor_name'] as String? ?? 'Yatri',
      type: json['type'] as String? ?? 'like',
      title: json['title'] as String? ?? '',
      body: json['body'] as String?,
      targetId: json['target_id'] as String?,
      isRead: (json['is_read'] as bool?) ?? false,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class WatchHistoryItem {
  final String vlogId;
  final String title;
  final String creatorName;
  final String destinationName;
  final String thumbnailUrl;
  final String youtubeUrl;
  final int progressSeconds;
  final int durationSeconds;
  final bool watchLater;
  final DateTime updatedAt;

  const WatchHistoryItem({
    required this.vlogId,
    required this.title,
    required this.creatorName,
    required this.destinationName,
    required this.thumbnailUrl,
    required this.youtubeUrl,
    this.progressSeconds = 0,
    this.durationSeconds = 0,
    this.watchLater = false,
    required this.updatedAt,
  });

  factory WatchHistoryItem.fromJson(Map<String, dynamic> json) {
    return WatchHistoryItem(
      vlogId: json['vlog_id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      creatorName: json['creator_name'] as String? ?? '',
      destinationName: json['destination_name'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String? ?? '',
      youtubeUrl: json['youtube_url'] as String? ?? '',
      progressSeconds: (json['progress_seconds'] as int?) ?? 0,
      durationSeconds: (json['duration_seconds'] as int?) ?? 0,
      watchLater: (json['watch_later'] as bool?) ?? false,
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class YatraPlaylistItem {
  final String vlogId;
  final String title;
  final String creatorName;
  final String thumbnailUrl;
  final String youtubeUrl;
  final String duration;

  const YatraPlaylistItem({
    required this.vlogId,
    required this.title,
    required this.creatorName,
    required this.thumbnailUrl,
    required this.youtubeUrl,
    required this.duration,
  });
}

class YatraPlaylist {
  final String id;
  final String title;
  final String description;
  final String circuit;
  final List<YatraPlaylistItem> items;

  const YatraPlaylist({
    required this.id,
    required this.title,
    required this.description,
    required this.circuit,
    required this.items,
  });
}

class SocialFeaturesService {
  static SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  // ---- 24h Ephemeral Stories ----
  static Future<List<EphemeralStoryItem>> fetchActiveStories() async {
    final supabase = _client;
    if (supabase == null) return _curatedEphemeralStories;
    try {
      final rows = await supabase
          .from('yatra_ephemeral_stories')
          .select()
          .gt('expires_at', DateTime.now().toUtc().toIso8601String())
          .order('created_at', ascending: false);
      final list = (rows as List)
          .map((r) =>
              EphemeralStoryItem.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
      return [...list, ..._curatedEphemeralStories];
    } catch (_) {
      return _curatedEphemeralStories;
    }
  }

  static Future<bool> postEphemeralStory({
    required String mediaUrl,
    String? caption,
    String? destination,
    bool closeFriendsOnly = false,
  }) async {
    final supabase = _client;
    final user = supabase?.auth.currentUser;
    if (supabase == null || user == null) return false;
    try {
      final authorName =
          (user.userMetadata?['full_name'] as String?)?.trim().isNotEmpty ==
                  true
              ? user.userMetadata!['full_name'] as String
              : (user.email?.split('@').first ?? 'Yatri');
      await supabase.from('yatra_ephemeral_stories').insert({
        'user_id': user.id,
        'author_name': authorName,
        'author_avatar_url': user.userMetadata?['avatar_url'],
        'media_url': mediaUrl.trim(),
        if (caption != null && caption.trim().isNotEmpty)
          'caption': caption.trim(),
        if (destination != null && destination.trim().isNotEmpty)
          'destination': destination.trim(),
        'close_friends_only': closeFriendsOnly,
      });
      return true;
    } catch (e) {
      debugPrint('postEphemeralStory error: $e');
      return false;
    }
  }

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static Future<void> likeEphemeralStory(String storyId) async {
    final supabase = _client;
    if (supabase == null || !_uuidRegex.hasMatch(storyId)) return;
    try {
      await supabase.rpc<int>(
        'increment_ephemeral_story_likes',
        params: {'p_story_id': storyId},
      );
    } catch (_) {}
  }

  static Future<List<EphemeralStoryComment>> fetchEphemeralStoryComments(
    String storyId,
  ) async {
    final supabase = _client;
    if (supabase == null || !_uuidRegex.hasMatch(storyId)) return [];
    try {
      final rows = await supabase
          .from('yatra_ephemeral_story_comments')
          .select()
          .eq('story_id', storyId)
          .order('created_at', ascending: true);
      return (rows as List)
          .map((r) => EphemeralStoryComment.fromJson(
              Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<EphemeralStoryComment?> addEphemeralStoryComment({
    required String storyId,
    required String authorName,
    required String text,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;
    final supabase = _client;
    if (supabase == null || !_uuidRegex.hasMatch(storyId)) {
      return EphemeralStoryComment(
        id: 'sc-${DateTime.now().millisecondsSinceEpoch}',
        storyId: storyId,
        authorName: authorName,
        text: clean,
        createdAt: DateTime.now(),
      );
    }
    try {
      final row = await supabase
          .from('yatra_ephemeral_story_comments')
          .insert({
            'story_id': storyId,
            if (supabase.auth.currentUser?.id != null)
              'user_id': supabase.auth.currentUser!.id,
            'author_name': authorName,
            'text': clean,
          })
          .select()
          .single();
      return EphemeralStoryComment.fromJson(Map<String, dynamic>.from(row));
    } catch (_) {
      return EphemeralStoryComment(
        id: 'sc-${DateTime.now().millisecondsSinceEpoch}',
        storyId: storyId,
        authorName: authorName,
        text: clean,
        createdAt: DateTime.now(),
      );
    }
  }

  // ---- Saved Collections / Trip Boards ----
  static Future<List<SavedCollection>> fetchCollections() async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return [];
    try {
      final rows = await supabase
          .from('yatra_saved_collections')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: true);
      return (rows as List)
          .map((r) =>
              SavedCollection.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<SavedCollection?> createCollection(String name) async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null || name.trim().isEmpty) return null;
    try {
      final row = await supabase
          .from('yatra_saved_collections')
          .insert({'user_id': uid, 'name': name.trim()})
          .select()
          .single();
      return SavedCollection.fromJson(Map<String, dynamic>.from(row));
    } catch (_) {
      return null;
    }
  }

  static Future<List<SavedItem>> fetchSavedItems({String? collectionId}) async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return [];
    try {
      var q = supabase.from('yatra_saved_items').select().eq('user_id', uid);
      if (collectionId != null) {
        q = q.eq('collection_id', collectionId);
      }
      final rows = await q.order('created_at', ascending: false);
      return (rows as List)
          .map((r) => SavedItem.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> saveToCollection({
    String? collectionId,
    required String itemType,
    required String itemRefId,
    required String title,
    String? subtitle,
    String? thumbnailUrl,
    String? mediaUrl,
  }) async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return false;
    try {
      await supabase.from('yatra_saved_items').upsert({
        if (collectionId != null) 'collection_id': collectionId,
        'user_id': uid,
        'item_type': itemType,
        'item_ref_id': itemRefId,
        'title': title,
        if (subtitle != null) 'subtitle': subtitle,
        if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
        if (mediaUrl != null) 'media_url': mediaUrl,
      }, onConflict: 'user_id,item_ref_id');
      return true;
    } catch (e) {
      debugPrint('saveToCollection error: $e');
      return false;
    }
  }

  // ---- Activity & Notifications ----
  static Future<List<YatraNotificationItem>> fetchNotifications() async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return [];
    try {
      final rows = await supabase
          .from('yatra_notifications')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(50);
      return (rows as List)
          .map((r) =>
              YatraNotificationItem.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> markAllNotificationsRead() async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return;
    try {
      await supabase
          .from('yatra_notifications')
          .update({'is_read': true})
          .eq('user_id', uid)
          .eq('is_read', false);
    } catch (_) {}
  }

  // ---- Watch History & Watch Later ----
  static Future<void> recordWatchHistory({
    required String vlogId,
    required String title,
    required String creatorName,
    required String destinationName,
    required String thumbnailUrl,
    required String youtubeUrl,
    bool? watchLater,
    int progressSeconds = 0,
  }) async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return;
    try {
      await supabase.from('yatra_watch_history').upsert({
        'user_id': uid,
        'vlog_id': vlogId,
        'title': title,
        'creator_name': creatorName,
        'destination_name': destinationName,
        'thumbnail_url': thumbnailUrl,
        'youtube_url': youtubeUrl,
        'progress_seconds': progressSeconds,
        if (watchLater != null) 'watch_later': watchLater,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,vlog_id');
    } catch (_) {}
  }

  static Future<List<WatchHistoryItem>> fetchWatchHistory({
    bool onlyWatchLater = false,
  }) async {
    final supabase = _client;
    final uid = supabase?.auth.currentUser?.id;
    if (supabase == null || uid == null) return [];
    try {
      var q = supabase.from('yatra_watch_history').select().eq('user_id', uid);
      if (onlyWatchLater) q = q.eq('watch_later', true);
      final rows = await q.order('updated_at', ascending: false).limit(30);
      return (rows as List)
          .map((r) =>
              WatchHistoryItem.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static final List<EphemeralStoryItem> _curatedEphemeralStories = [
    EphemeralStoryItem(
      id: 'ephemeral-ambaji',
      userId: 'seed-ambaji',
      authorName: 'Ambaji Live',
      mediaUrl:
          'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=900&q=80',
      caption: 'Morning Mangla Aarti crowd smooth — Gabbar ropeway open!',
      destination: 'Ambaji',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    EphemeralStoryItem(
      id: 'ephemeral-abu',
      userId: 'seed-abu',
      authorName: 'Mount Abu',
      mediaUrl:
          'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=900&q=80',
      caption: 'Golden sunset breeze at Nakki Lake & Toad Rock',
      destination: 'Mount Abu',
      createdAt: DateTime.now().subtract(const Duration(hours: 4)),
    ),
    EphemeralStoryItem(
      id: 'ephemeral-kashi',
      userId: 'seed-kashi',
      authorName: 'Kashi Ghats',
      mediaUrl:
          'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=900&q=80',
      caption: 'Dashashwamedh evening Aarti preparations underway',
      destination: 'Varanasi',
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    ),
  ];

  static const List<YatraPlaylist> curatedPlaylists = [
    YatraPlaylist(
      id: 'pl-shaktipeeth',
      title: 'Ambaji & Mount Abu Family Circuit',
      description: '2-day pilgrimage & heritage route with senior-friendly ropeway tips.',
      circuit: 'Ambaji & Mount Abu',
      items: [
        YatraPlaylistItem(
          vlogId: 'vlog-001',
          title: 'Ambaji Temple & Gabbar Hill Ropeway Full Yatra Vlog',
          creatorName: 'Bharat Yatra Vlogs',
          thumbnailUrl:
              'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1000&q=80',
          youtubeUrl:
              'https://www.youtube.com/results?search_query=Ambaji+Temple+Gabbar+Hill+Yatra+Vlog',
          duration: '14:28',
        ),
        YatraPlaylistItem(
          vlogId: 'vlog-002',
          title: 'Dilwara Jain Temples & Nakki Lake Sunset | Mount Abu',
          creatorName: 'Sacred Trails India',
          thumbnailUrl:
              'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=1000&q=80',
          youtubeUrl:
              'https://www.youtube.com/results?search_query=Dilwara+Temples+Mount+Abu+Vlog',
          duration: '18:45',
        ),
      ],
    ),
    YatraPlaylist(
      id: 'pl-jyotirlinga',
      title: 'Sacred Ghats & Jyotirlinga Series',
      description: 'Kashi Vishwanath, Somnath Light & Sound, and evening Aarti guides.',
      circuit: 'Pan-India Sacred',
      items: [
        YatraPlaylistItem(
          vlogId: 'vlog-003',
          title: 'Varanasi Ganga Aarti & Kashi Vishwanath Corridor',
          creatorName: 'Kashi Diaries',
          thumbnailUrl:
              'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=1000&q=80',
          youtubeUrl:
              'https://www.youtube.com/results?search_query=Varanasi+Ganga+Aarti+Full+Vlog',
          duration: '22:10',
        ),
        YatraPlaylistItem(
          vlogId: 'vlog-004',
          title: 'Somnath Jyotirlinga & Arabian Sea Coast',
          creatorName: 'Gujarat Pilgrim',
          thumbnailUrl:
              'https://images.unsplash.com/photo-1598890777032-bde835ba27c2?auto=format&fit=crop&w=1000&q=80',
          youtubeUrl:
              'https://www.youtube.com/results?search_query=Somnath+Jyotirlinga+Temple+Vlog',
          duration: '16:05',
        ),
      ],
    ),
  ];
}
