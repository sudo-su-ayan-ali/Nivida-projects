import '../models/yatra_story_model.dart';

abstract class CommunityRepository {
  /// Fetch list of community stories, optionally filtered by destination, attractionId, or category
  Future<List<YatraStoryModel>> getStories({
    String? destination,
    String? attractionId,
    String? category,
    String? mediaType,
  });

  /// Submit a new Yatra story or review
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
  });

  /// Upload or register a sacred darshan photo, reel or snap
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
  });

  /// Like a story to foster community support
  Future<void> likeStory(String storyId);

  /// Add a devotee comment on a story/reel
  Future<YatraComment> addComment({
    required String storyId,
    required String authorName,
    required String text,
  });
}
