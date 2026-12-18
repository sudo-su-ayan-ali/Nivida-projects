import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../community/domain/models/yatra_story_model.dart';

class PublicCreatorProfile {
  final String id;
  final String username;
  final String fullName;
  final String? avatarUrl;
  final String? homeCity;
  final String? bio;
  final int followersCount;
  final int followingCount;
  final bool isFollowing;

  const PublicCreatorProfile({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    this.homeCity,
    this.bio,
    this.followersCount = 0,
    this.followingCount = 0,
    this.isFollowing = false,
  });

  String get handle => username.isNotEmpty
      ? '@$username'
      : '@${fullName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';

  PublicCreatorProfile copyWith({
    int? followersCount,
    int? followingCount,
    bool? isFollowing,
  }) {
    return PublicCreatorProfile(
      id: id,
      username: username,
      fullName: fullName,
      avatarUrl: avatarUrl,
      homeCity: homeCity,
      bio: bio,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }

  factory PublicCreatorProfile.fromJson(
    Map<String, dynamic> json, {
    int followersCount = 0,
    int followingCount = 0,
    bool isFollowing = false,
  }) {
    final name = (json['full_name'] as String?)?.trim() ?? '';
    final email = (json['email'] as String?)?.trim() ?? '';
    final fallbackName = name.isNotEmpty
        ? name
        : (email.isNotEmpty ? email.split('@').first : 'Yatri');
    final username = (json['username'] as String?)?.trim() ?? '';

    return PublicCreatorProfile(
      id: json['id'] as String,
      username: username,
      fullName: fallbackName,
      avatarUrl: json['avatar_url'] as String?,
      homeCity: json['home_city'] as String?,
      bio: json['bio'] as String?,
      followersCount: followersCount,
      followingCount: followingCount,
      isFollowing: isFollowing,
    );
  }
}

class SocialProfileService {
  static Future<List<PublicCreatorProfile>> searchAccounts(
    String query, {
    SupabaseClient? client,
  }) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final clean = query.trim().replaceFirst(RegExp(r'^@+'), '');
      var req = supabase
          .from('profiles')
          .select('id, username, full_name, email, avatar_url, home_city, bio');

      if (clean.isNotEmpty) {
        req = req.or('username.ilike.%$clean%,full_name.ilike.%$clean%');
      }

      final rows = await req.order('created_at', ascending: false).limit(30);
      return (rows as List)
          .map((r) => PublicCreatorProfile.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('SocialProfileService.searchAccounts error: $e');
      return [];
    }
  }

  static Future<({int followers, int following, bool isFollowing})>
      getFollowStats(
    String targetUserId, {
    SupabaseClient? client,
  }) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final currentId = supabase.auth.currentUser?.id;

      final followersRows = await supabase
          .from('user_follows')
          .select('follower_id')
          .eq('following_id', targetUserId);
      final followingRows = await supabase
          .from('user_follows')
          .select('following_id')
          .eq('follower_id', targetUserId);

      final followerIds = (followersRows as List)
          .map((e) => (e as Map)['follower_id'] as String)
          .toSet();

      return (
        followers: followerIds.length,
        following: (followingRows as List).length,
        isFollowing: currentId != null && followerIds.contains(currentId),
      );
    } catch (_) {
      return (followers: 0, following: 0, isFollowing: false);
    }
  }

  static Future<PublicCreatorProfile?> fetchPublicProfile({
    String? userId,
    String? authorName,
    SupabaseClient? client,
  }) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      Map<String, dynamic>? row;

      if (userId != null && userId.isNotEmpty) {
        row = await supabase
            .from('profiles')
            .select('id, username, full_name, email, avatar_url, home_city, bio')
            .eq('id', userId)
            .maybeSingle();
      } else if (authorName != null && authorName.trim().isNotEmpty) {
        final clean = authorName.trim().replaceFirst(RegExp(r'^@+'), '');
        final list = await supabase
            .from('profiles')
            .select('id, username, full_name, email, avatar_url, home_city, bio')
            .or('username.ilike.$clean,full_name.ilike.%$clean%')
            .limit(1);
        if ((list as List).isNotEmpty) {
          row = Map<String, dynamic>.from(list.first as Map);
        }
      }

      if (row == null) return null;
      final stats = await getFollowStats(row['id'] as String, client: supabase);
      return PublicCreatorProfile.fromJson(
        row,
        followersCount: stats.followers,
        followingCount: stats.following,
        isFollowing: stats.isFollowing,
      );
    } catch (e) {
      debugPrint('SocialProfileService.fetchPublicProfile error: $e');
      return null;
    }
  }

  static Future<List<YatraStoryModel>> fetchCreatorStories({
    String? userId,
    String? authorName,
    SupabaseClient? client,
  }) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      var query = supabase
          .from('yatra_stories')
          .select('*, yatra_story_comments(*)');
      if (userId != null && userId.isNotEmpty) {
        query = query.eq('user_id', userId);
      } else if (authorName != null && authorName.isNotEmpty) {
        query = query.ilike('author_name', authorName);
      } else {
        return [];
      }
      final rows = await query.order('created_at', ascending: false);
      return (rows as List)
          .map((r) => YatraStoryModel.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> toggleFollow({
    required String targetUserId,
    required bool currentlyFollowing,
    SupabaseClient? client,
  }) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final currentId = supabase.auth.currentUser?.id;
      if (currentId == null || currentId == targetUserId) return currentlyFollowing;

      if (currentlyFollowing) {
        await supabase
            .from('user_follows')
            .delete()
            .eq('follower_id', currentId)
            .eq('following_id', targetUserId);
        return false;
      } else {
        await supabase.from('user_follows').insert({
          'follower_id': currentId,
          'following_id': targetUserId,
        });
        return true;
      }
    } catch (e) {
      debugPrint('SocialProfileService.toggleFollow error: $e');
      return currentlyFollowing;
    }
  }
}
