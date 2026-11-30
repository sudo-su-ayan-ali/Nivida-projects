import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trip_planner_app/features/community/domain/models/yatra_story_model.dart';
import 'package:trip_planner_app/features/community/domain/repositories/community_repository.dart';
import 'package:trip_planner_app/features/community/data/repositories/community_repository_impl.dart';
import 'package:trip_planner_app/features/community/presentation/controllers/community_controller.dart';
import 'package:trip_planner_app/features/community/presentation/screens/community_feed_screen.dart';
import 'package:trip_planner_app/features/community/presentation/screens/story_composer_screen.dart';
import 'package:trip_planner_app/features/community/presentation/screens/photo_uploader_screen.dart';

class MockCommunityRepository implements CommunityRepository {
  final List<YatraStoryModel> _stories = [
    YatraStoryModel(
      id: 'mock-001',
      authorName: 'Aarav Sharma',
      authorCity: 'Jaipur',
      title: 'Peaceful Dilwara Sunset Yatra',
      targetDestination: 'Mount Abu',
      category: 'story',
      content: 'Incredible marble carvings and serene sunset at Sunset Point.',
      rating: 5,
      isVerified: true,
      likesCount: 12,
      createdAt: DateTime.now(),
    ),
    YatraStoryModel(
      id: 'mock-002',
      authorName: 'Bhavna Patel',
      authorCity: 'Ahmedabad',
      title: 'Gabbar Hill Ropeway Tips for Seniors',
      targetDestination: 'Ambaji',
      category: 'elder_guidance',
      content: 'Ropeway ticket counter opens early. Smooth darshan experience.',
      rating: 5,
      isVerified: true,
      likesCount: 25,
      createdAt: DateTime.now(),
    ),
  ];

  @override
  Future<List<YatraStoryModel>> getStories({
    String? destination,
    String? attractionId,
    String? category,
    String? mediaType,
  }) async {
    return _stories.where((s) {
      if (destination != null && destination != 'All' && !s.targetDestination.contains(destination)) {
        return false;
      }
      if (category != null && category != 'all' && s.category != category) {
        return false;
      }
      if (mediaType != null && mediaType != 'all' && s.mediaType != mediaType) {
        return false;
      }
      return true;
    }).toList();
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
    final story = YatraStoryModel(
      id: 'mock-new-${DateTime.now().millisecondsSinceEpoch}',
      authorName: authorName ?? 'Devotee Yatri',
      authorCity: authorCity,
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
      isVerified: true,
      likesCount: 0,
      createdAt: DateTime.now(),
    );
    _stories.insert(0, story);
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
      title: 'Sacred Darshan Moments at $destination',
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

  @override
  Future<void> likeStory(String storyId) async {}

  @override
  Future<YatraComment> addComment({
    required String storyId,
    required String authorName,
    required String text,
  }) async {
    final comment = YatraComment(
      id: 'cmt-mock-${DateTime.now().millisecondsSinceEpoch}',
      authorName: authorName,
      text: text,
      createdAt: DateTime.now(),
    );
    final idx = _stories.indexWhere((s) => s.id == storyId);
    if (idx != -1) {
      _stories[idx] = _stories[idx].copyWith(
        comments: [..._stories[idx].comments, comment],
      );
    }
    return comment;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Community Domain & Repository Tests', () {
    test('YatraStoryModel parses and serializes correctly', () {
      final now = DateTime.now();
      final model = YatraStoryModel(
        id: 'story-123',
        authorName: 'Kavita Joshi',
        authorCity: 'Palanpur',
        title: 'Morning Aarti Grace',
        targetDestination: 'Ambaji',
        category: 'darshan_tip',
        content: 'Chausath Yogini Aarti was deeply moving.',
        rating: 5,
        likesCount: 10,
        createdAt: now,
      );

      final json = model.toJson();
      expect(json['id'], 'story-123');
      expect(json['author_name'], 'Kavita Joshi');

      final fromJson = YatraStoryModel.fromJson(json);
      expect(fromJson.id, model.id);
      expect(fromJson.authorName, model.authorName);
      expect(fromJson.category, 'darshan_tip');
      expect(fromJson.rating, 5);
    });

    test('CommunityRepositoryImpl fallback loads curated seeds', () async {
      final repo = CommunityRepositoryImpl();
      final stories = await repo.getStories();
      expect(stories.isNotEmpty, true);
      expect(stories.any((s) => s.targetDestination == 'Ambaji'), true);
      expect(stories.any((s) => s.targetDestination == 'Mount Abu'), true);
    });
  });

  group('Community UI Widget Tests', () {
    testWidgets('CommunityFeedScreen displays filter chips, stories, and contribute FAB', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            communityRepositoryProvider.overrideWithValue(MockCommunityRepository()),
          ],
          child: const MaterialApp(
            home: CommunityFeedScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Sacred Yatra Stories & Reviews'), findsOneWidget);
      expect(find.text('Ambaji'), findsOneWidget);
      expect(find.text('Mount Abu'), findsOneWidget);
      expect(find.text('Peaceful Dilwara Sunset Yatra'), findsOneWidget);
      expect(find.text('Contribute'), findsOneWidget);
    });

    testWidgets('StoryComposerScreen renders input fields and validates requirements', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            communityRepositoryProvider.overrideWithValue(MockCommunityRepository()),
          ],
          child: const MaterialApp(
            home: StoryComposerScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Share Yatra Story / Review'), findsOneWidget);
      expect(find.text('Target Destination / Sacred Circuit'), findsOneWidget);
      expect(find.text('Publish Yatra Story'), findsOneWidget);

      // Scroll to button and tap with empty fields
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a title'), findsOneWidget);
    });

    testWidgets('PhotoUploaderScreen renders sample darshan moments and camera capture buttons', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            communityRepositoryProvider.overrideWithValue(MockCommunityRepository()),
          ],
          child: const MaterialApp(
            home: PhotoUploaderScreen(initialMediaType: 'photo'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Capture & Upload Sacred Moments'), findsOneWidget);
      expect(find.text('Record Video / Reel'), findsOneWidget);
      expect(find.text('Snap Darshan Photo'), findsOneWidget);
      expect(find.text('Publish Darshan Photo'), findsOneWidget);
    });

    testWidgets('ReelPlayerSheet renders controls and opens comments sheet', (tester) async {
      final testStory = YatraStoryModel(
        id: 'test-reel-01',
        authorName: 'Aarav Devotee',
        authorCity: 'Ambaji',
        title: 'Divine Aarti Moments',
        targetDestination: 'Ambaji',
        category: 'ritual_review',
        mediaType: 'reel',
        content: 'Blissful aarti experience.',
        rating: 5,
        likesCount: 15,
        comments: [
          YatraComment(
            id: 'c1',
            authorName: 'Priyesh',
            text: 'Jai Mata Di!',
            createdAt: DateTime.now(),
          ),
        ],
        createdAt: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReelPlayerSheet(story: testStory),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('YATRA REEL'), findsOneWidget);
      expect(find.text('Divine Aarti Moments'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      expect(find.text('1'), findsOneWidget); // comment count

      // Open comments
      await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Darshan Comments (1)'), findsOneWidget);
      expect(find.text('Jai Mata Di!'), findsOneWidget);
    });
  });
}
