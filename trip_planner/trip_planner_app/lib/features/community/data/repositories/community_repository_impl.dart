import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/yatra_story_model.dart';
import '../../domain/repositories/community_repository.dart';

class CommunityRepositoryImpl implements CommunityRepository {
  final SupabaseClient? supabaseClient;
  static const String _kLocalStoriesKey = 'cached_yatra_community_stories_v1';

  CommunityRepositoryImpl({this.supabaseClient});

  // Curated initial seed stories for Ambaji, Mount Abu, and pan-India circuits
  static final List<YatraStoryModel> _curatedSeedStories = [
    YatraStoryModel(
      id: 'story-seed-001',
      authorName: 'Rameshwar Vyas',
      authorCity: 'Ahmedabad',
      title: 'Sunrise Darshan & Gabbar Ropeway with Senior Parents',
      targetDestination: 'Ambaji',
      category: 'elder_guidance',
      content:
          'We visited Ambaji Temple during early morning Chausath Yogini Aarti. The ropeway (Udan Khatola) to Gabbar Hill made the journey effortless for my 74-year-old mother. Highly recommend reaching the ropeway counter before 7:30 AM to avoid long queues.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Magnificent view of Gabbar Hill peak and Akhand Jyoti shrine',
      isVerified: true,
      likesCount: 38,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    YatraStoryModel(
      id: 'story-seed-002',
      authorName: 'Meenakshi Dave',
      authorCity: 'Udaipur',
      title: 'Peaceful Dilwara Marble Architecture & Sunset at Nakki Lake',
      targetDestination: 'Mount Abu',
      category: 'story',
      content:
          'Dilwara Jain temples offer the most stunning, intricate marble carvings in the country. Note that photography is strictly prohibited inside the main sanctum to preserve sacred sanctity. Wear full modest clothing.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1590050752117-238cb0fb12b1?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Nakki Lake during tranquil evening sunset',
      isVerified: true,
      likesCount: 54,
      createdAt: DateTime.now().subtract(const Duration(days: 4)),
    ),
    YatraStoryModel(
      id: 'story-seed-003',
      authorName: 'Sanjay Shah',
      authorCity: 'Surat',
      title: 'Chauvihar Satvik Dining Guide in Ambaji',
      targetDestination: 'Ambaji',
      category: 'darshan_tip',
      content:
          'For Jain yatris, the Devasthan Trust Bhojan Shala and nearby Jain Dharamshalas serve authentic Chauvihar bhojan strictly before sunset. Ensure token collection before 5:00 PM.',
      rating: 5,
      photoUrl:
          'https://images.unsplash.com/photo-1610057099443-fde8c4d50f91?auto=format&fit=crop&w=800&q=80',
      photoCaption: 'Freshly prepared pure satvik thali at Bhojanalaya',
      isVerified: true,
      likesCount: 29,
      createdAt: DateTime.now().subtract(const Duration(days: 6)),
    ),
  ];

  @override
  Future<List<YatraStoryModel>> getStories({
    String? destination,
    String? category,
  }) async {
    List<YatraStoryModel> results = [];

    // 1. Try Supabase remote fetch if available
    if (supabaseClient != null) {
      try {
        var query = supabaseClient!.from('yatra_stories').select();

        if (destination != null && destination != 'All') {
          query = query.ilike('target_destination', '%$destination%');
        }
        if (category != null && category != 'all') {
          query = query.eq('category', category);
        }

        final res = await query.order('created_at', ascending: false);
        final list = (res as List)
            .map((row) => YatraStoryModel.fromJson(Map<String, dynamic>.from(row as Map)))
            .toList();
        if (list.isNotEmpty) {
          results = list;
        }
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
    if (category != null && category != 'all') {
      results = results.where((s) => s.category == category).toList();
    }

    return results;
  }

  @override
  Future<YatraStoryModel> createStory({
    required String title,
    required String destination,
    required String category,
    required String content,
    required int rating,
    String? photoUrl,
    String? photoCaption,
    String? authorName,
    String? authorCity,
  }) async {
    final story = YatraStoryModel(
      id: 'story-${DateTime.now().millisecondsSinceEpoch}',
      authorName: authorName ?? 'Devotee Yatri',
      authorCity: authorCity ?? 'Gujarat / Rajasthan',
      title: title,
      targetDestination: destination,
      category: category,
      content: content,
      rating: rating,
      photoUrl: photoUrl,
      photoCaption: photoCaption,
      isVerified: true,
      likesCount: 1,
      createdAt: DateTime.now(),
    );

    // Save to Supabase if available
    if (supabaseClient != null) {
      try {
        await supabaseClient!.from('yatra_stories').insert(story.toJson());
      } catch (_) {
        // Fallback to local persistence
      }
    }

    await _saveLocalStory(story);
    return story;
  }

  @override
  Future<YatraStoryModel> uploadDarshanPhoto({
    required String destination,
    required String photoUrl,
    required String caption,
    String? darshanTip,
    String? authorName,
  }) async {
    return createStory(
      title: 'Sacred Darshan Moments at $destination',
      destination: destination,
      category: 'story',
      content: darshanTip ?? caption,
      rating: 5,
      photoUrl: photoUrl,
      photoCaption: caption,
      authorName: authorName,
    );
  }

  @override
  Future<void> likeStory(String storyId) async {
    final prefs = await SharedPreferences.getInstance();
    final likedList = prefs.getStringList('liked_yatra_story_ids') ?? [];
    if (!likedList.contains(storyId)) {
      likedList.add(storyId);
      await prefs.setStringList('liked_yatra_story_ids', likedList);
    }
  }

  Future<List<YatraStoryModel>> _loadLocalStories() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_kLocalStoriesKey);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }
    try {
      final List<dynamic> decoded = jsonDecode(rawJson) as List<dynamic>;
      return decoded
          .map((item) => YatraStoryModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocalStory(YatraStoryModel story) async {
    final current = await _loadLocalStories();
    current.insert(0, story);
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(current.map((s) => s.toJson()).toList());
    await prefs.setString(_kLocalStoriesKey, jsonStr);
  }
}
