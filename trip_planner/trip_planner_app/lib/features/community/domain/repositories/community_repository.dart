import '../models/yatra_story_model.dart';

abstract class CommunityRepository {
  /// Fetch list of community stories, optionally filtered by destination or category
  Future<List<YatraStoryModel>> getStories({
    String? destination,
    String? category,
  });

  /// Submit a new Yatra story or review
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
  });

  /// Upload or register a sacred darshan photo
  Future<YatraStoryModel> uploadDarshanPhoto({
    required String destination,
    required String photoUrl,
    required String caption,
    String? darshanTip,
    String? authorName,
  });

  /// Like a story to foster community support
  Future<void> likeStory(String storyId);
}
