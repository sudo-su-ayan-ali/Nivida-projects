import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/yatra_story_model.dart';
import '../../domain/repositories/community_repository.dart';

class CommunityRepositoryImpl implements CommunityRepository {
  final SupabaseClient? supabaseClient;
  static const String _kLocalStoriesKey = 'cached_yatra_community_stories_v2';

  CommunityRepositoryImpl({this.supabaseClient});

  // Curated initial seed stories and viral Reels/Snaps for Ambaji, Mount Abu, and pan-India circuits
  static final List<YatraStoryModel> _curatedSeedStories = [
    // 1. Reel at Ambaji Temple
    YatraStoryModel(
      id: 'story-seed-001',
      authorName: 'Rameshwar Vyas',
      authorCity: 'Ahmedabad',
      title: 'Sunrise Darshan & Gabbar Ropeway with Senior Parents',
      targetDestination: 'Ambaji',
      attractionId: 'attraction-001',
      category: 'elder_guidance',
      mediaType: 'reel',
      content:
          'We visited Ambaji Temple during early morning Chausath Yogini Aarti. The ropeway (Udan Khatola) to Gabbar Hill made the journey effortless for my 74-year-old mother. Watch the morning dhwaj and chants in this reel!',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Magnificent view of Gabbar Hill peak and Akhand Jyoti shrine',
      videoUrl: 'https://assets.mixkit.co/videos/preview/mixkit-sun-setting-over-the-mountains-43405-large.mp4',
      reelAudioTitle: 'Ambaji Temple Shankhnaad & Mangla Aarti (Official Audio)',
      viewsCount: 1420,
      isVerified: true,
      likesCount: 384,
      comments: [
        YatraComment(
          id: 'c-001',
          authorName: 'Priyesh Mehta',
          text: 'Har Har Mahadev! The Gabbar ropeway was very quick and smooth.',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        YatraComment(
          id: 'c-002',
          authorName: 'Kavita Joshi',
          text: 'Bolo Ambey Maat ki Jai! Mangla aarti is blissful 🙏',
          createdAt: DateTime.now().subtract(const Duration(hours: 12)),
        ),
      ],
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    // 2. Snap at Dilwara Temples (Mount Abu)
    YatraStoryModel(
      id: 'story-seed-002',
      authorName: 'Meenakshi Dave',
      authorCity: 'Udaipur',
      title: 'Peaceful Dilwara Marble Architecture & Sunset at Nakki Lake',
      targetDestination: 'Mount Abu',
      attractionId: 'attraction-002',
      category: 'story',
      mediaType: 'snap',
      content:
          'Dilwara Jain temples offer the most stunning, intricate marble carvings in the country. Note that photography is strictly prohibited inside the main sanctum to preserve sacred sanctity. Wear full modest clothing.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Nakki Lake during tranquil evening sunset',
      reelAudioTitle: 'Serene Flute Raga Bhairavi',
      viewsCount: 890,
      isVerified: true,
      likesCount: 254,
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
    ),
    // 3. Chauvihar Satvik dining story at Ambaji
    YatraStoryModel(
      id: 'story-seed-003',
      authorName: 'Sanjay Shah',
      authorCity: 'Surat',
      title: 'Chauvihar Satvik Dining Guide in Ambaji',
      targetDestination: 'Ambaji',
      attractionId: 'attraction-001',
      category: 'darshan_tip',
      mediaType: 'photo',
      content:
          'For Jain yatris, the Devasthan Trust Bhojan Shala and nearby Jain Dharamshalas serve authentic Chauvihar bhojan strictly before sunset. Ensure token collection before 5:00 PM.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1610057099443-fde8c4d50f91?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Freshly prepared pure satvik thali at Bhojanalaya',
      viewsCount: 650,
      isVerified: true,
      likesCount: 129,
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
    ),
    // 4. Viral Reel at Varanasi Kashi Vishwanath / Ganga Ghats
    YatraStoryModel(
      id: 'story-seed-004',
      authorName: 'Ananya Sharma',
      authorCity: 'Varanasi',
      title: 'Divine Evening Ganga Aarti at Dashashwamedh Ghat',
      targetDestination: 'Varanasi',
      attractionId: 'attraction-003',
      category: 'ritual_review',
      mediaType: 'reel',
      content:
          'Experiencing the Maha Aarti from a boat at Dashashwamedh Ghat is unmatched. The synchronization of seven pujaris with large brass lamps creates pure spiritual bliss.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Maha Aarti brass lamps glowing over sacred Ganga waters',
      videoUrl: 'https://assets.mixkit.co/videos/preview/mixkit-hands-holding-a-small-candle-on-a-river-42994-large.mp4',
      reelAudioTitle: 'Har Har Gange • Shiv Stuti Maha Mantra',
      viewsCount: 3820,
      isVerified: true,
      likesCount: 940,
      comments: [
        YatraComment(
          id: 'c-003',
          authorName: 'Sunil Pandey',
          text: 'Har Har Gange! Truly divine experience at Dashashwamedh Ghat.',
          createdAt: DateTime.now().subtract(const Duration(hours: 5)),
        ),
      ],
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
    // 5. Sunset Snap at Somnath Jyotirlinga
    YatraStoryModel(
      id: 'story-seed-005',
      authorName: 'Kishore Trivedi',
      authorCity: 'Rajkot',
      title: 'Arabian Sea Waves Crashing at Somnath Mandir Steps',
      targetDestination: 'Somnath',
      attractionId: 'attraction-004',
      category: 'story',
      mediaType: 'snap',
      content:
          'The evening Sound & Light show (7:45 PM) narrated by Amitabh Bachchan is mandatory for history lovers. Security does not allow mobile phones inside the temple complex.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1598890777032-bde835ba27c2?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Somnath Temple shikhara against the crimson setting sun',
      reelAudioTitle: 'Om Namah Shivaya Soundscape',
      viewsCount: 2100,
      isVerified: true,
      likesCount: 670,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    // 6. Guru Ka Langar Reel at Golden Temple Amritsar
    YatraStoryModel(
      id: 'story-seed-006',
      authorName: 'Gurpreet Singh',
      authorCity: 'Amritsar',
      title: 'World’s Largest Community Kitchen • Sri Harmandir Sahib Langar',
      targetDestination: 'Amritsar',
      attractionId: 'attraction-005',
      category: 'story',
      mediaType: 'reel',
      content:
          'Over 100,000 devotees served fresh satvik meals every single day with unconditional love and seva. Beautiful peaceful experience.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1609342122563-a43ac8917a3a?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Golden reflections of Harmandir Sahib in the holy Amrit Sarovar',
      videoUrl: 'https://assets.mixkit.co/videos/preview/mixkit-waves-in-the-water-1164-large.mp4',
      reelAudioTitle: 'Mool Mantar & Gurbani Kirtan Live',
      viewsCount: 4500,
      isVerified: true,
      likesCount: 1320,
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
    ),
  ];

  @override
  Future<List<YatraStoryModel>> getStories({
    String? destination,
    String? attractionId,
    String? category,
    String? mediaType,
  }) async {
    List<YatraStoryModel> results = [];

    // 1. Try Supabase remote fetch if available
    if (supabaseClient != null) {
      try {
        var query = supabaseClient!
            .from('yatra_stories')
            .select('*, yatra_story_comments(*)');

        if (destination != null && destination != 'All') {
          query = query.ilike('target_destination', '%$destination%');
        }
        if (attractionId != null) {
          query = query.eq('attraction_id', attractionId);
        }
        if (category != null && category != 'all') {
          query = query.eq('category', category);
        }
        if (mediaType != null && mediaType != 'all') {
          query = query.eq('media_type', mediaType);
        }

        final res = await query.order('created_at', ascending: false);
        final remoteList = (res as List)
            .map((row) => YatraStoryModel.fromJson(Map<String, dynamic>.from(row as Map)))
            .toList();
        final localStories = await _loadLocalStories();
        final seenKeys = <String>{};
        results = [
          ...remoteList,
          ...localStories,
          ..._curatedSeedStories,
        ].where((s) {
          final key = s.videoUrl?.trim().isNotEmpty == true ? s.videoUrl!.trim() : s.id;
          return seenKeys.add(key);
        }).toList();
      } catch (_) {
        // Fallback to local storage on network/permission error
      }
    }

    // 2. Load from local SharedPreferences cache
    if (results.isEmpty) {
      final localStories = await _loadLocalStories();
      results = [...localStories, ..._curatedSeedStories];
    }

    // Apply filters locally if fallback used
    if (destination != null && destination != 'All') {
      results = results
          .where((s) => s.targetDestination
              .toLowerCase()
              .contains(destination.toLowerCase()))
          .toList();
    }
    if (attractionId != null) {
      results = results.where((s) => s.attractionId == attractionId || s.targetDestination.toLowerCase().contains(attractionId.toLowerCase())).toList();
    }
    if (category != null && category != 'all') {
      results = results.where((s) => s.category == category).toList();
    }
    if (mediaType != null && mediaType != 'all') {
      results = results.where((s) => s.mediaType == mediaType).toList();
    }

    return results;
  }

  @override
  Future<YatraStoryModel> createStory({
    required String title,
    required String destination,
    String? attractionId,
    required String category,
    String mediaType = 'photo',
    required String content,
    required int rating,
    String? photoUrl,
    String? photoCaption,
    String? videoUrl,
    String? reelAudioTitle,
    String? authorName,
    String? authorCity,
  }) async {
    final currentUserId = supabaseClient?.auth.currentUser?.id;
    var story = YatraStoryModel(
      id: 'story-${DateTime.now().millisecondsSinceEpoch}',
      userId: currentUserId,
      authorName: authorName ?? 'Devotee Yatri',
      authorCity: authorCity ?? 'Gujarat / Rajasthan',
      title: title,
      targetDestination: destination,
      attractionId: attractionId,
      category: category,
      mediaType: mediaType,
      content: content,
      rating: rating,
      photoUrl: photoUrl,
      photoCaption: photoCaption,
      videoUrl: videoUrl,
      reelAudioTitle: reelAudioTitle,
      viewsCount: 1,
      isVerified: true,
      likesCount: 1,
      createdAt: DateTime.now(),
    );

    // Save to Supabase so all accounts can see this public post/reel
    if (supabaseClient != null) {
      try {
        final inserted = await supabaseClient!
            .from('yatra_stories')
            .insert(story.toSupabaseInsertJson())
            .select()
            .single();
        story = YatraStoryModel.fromJson(Map<String, dynamic>.from(inserted));
      } catch (_) {
        // Fallback to local persistence when offline/unauthenticated
      }
    }

    await _saveLocalStory(story);
    return story;
  }

  @override
  Future<YatraStoryModel> uploadDarshanPhoto({
    required String destination,
    String? attractionId,
    required String photoUrl,
    required String caption,
    String mediaType = 'photo',
    String? videoUrl,
    String? reelAudioTitle,
    String? darshanTip,
    String? authorName,
  }) async {
    return createStory(
      title: 'Sacred Moments & Reels at $destination',
      destination: destination,
      attractionId: attractionId,
      category: 'story',
      mediaType: mediaType,
      content: darshanTip ?? caption,
      rating: 5,
      photoUrl: photoUrl,
      photoCaption: caption,
      videoUrl: videoUrl,
      reelAudioTitle: reelAudioTitle,
      authorName: authorName,
    );
  }

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  @override
  Future<void> likeStory(String storyId) async {
    if (supabaseClient != null && _uuidRegex.hasMatch(storyId)) {
      try {
        await supabaseClient!.rpc(
          'increment_story_likes',
          params: {'p_story_id': storyId},
        );
      } catch (_) {}
    }

    final prefs = await SharedPreferences.getInstance();
    final likedList = prefs.getStringList('liked_yatra_story_ids') ?? [];
    if (!likedList.contains(storyId)) {
      likedList.add(storyId);
      await prefs.setStringList('liked_yatra_story_ids', likedList);
    }
  }

  @override
  Future<YatraComment> addComment({
    required String storyId,
    required String authorName,
    required String text,
  }) async {
    var comment = YatraComment(
      id: 'cmt-${DateTime.now().millisecondsSinceEpoch}',
      authorName: authorName,
      text: text,
      createdAt: DateTime.now(),
    );

    if (supabaseClient != null && _uuidRegex.hasMatch(storyId)) {
      try {
        final inserted = await supabaseClient!
            .from('yatra_story_comments')
            .insert({
              'story_id': storyId,
              if (supabaseClient!.auth.currentUser?.id != null)
                'user_id': supabaseClient!.auth.currentUser!.id,
              'author_name': authorName,
              'text': text,
            })
            .select()
            .single();
        comment = YatraComment.fromJson(Map<String, dynamic>.from(inserted));
      } catch (_) {}
    }

    // Save to local cache
    try {
      final current = await _loadLocalStories();
      final index = current.indexWhere((s) => s.id == storyId);
      if (index != -1) {
        final story = current[index];
        final updatedStory = story.copyWith(
          comments: [...story.comments, comment],
        );
        current[index] = updatedStory;
        final prefs = await SharedPreferences.getInstance();
        final jsonStr = jsonEncode(current.map((s) => s.toJson()).toList());
        await prefs.setString(_kLocalStoriesKey, jsonStr);
      }
    } catch (_) {}

    return comment;
  }

  Future<List<YatraStoryModel>> _loadLocalStories() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawJson = prefs.getString(_kLocalStoriesKey);
      if (rawJson == null || rawJson.isEmpty) {
        return [];
      }
      final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
      return decoded
          .map((item) => YatraStoryModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocalStory(YatraStoryModel story) async {
    try {
      final current = await _loadLocalStories();
      current.insert(0, story);
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(current.map((s) => s.toJson()).toList());
      await prefs.setString(_kLocalStoriesKey, jsonStr);
    } catch (_) {
      // Ignored in headless/test environments
    }
  }
}
