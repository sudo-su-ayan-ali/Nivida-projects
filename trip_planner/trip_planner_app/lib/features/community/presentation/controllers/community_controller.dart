import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/networking/supabase_client.dart';
import '../../data/repositories/community_repository_impl.dart';
import '../../data/services/youtube_channel_sync_service.dart';
import '../../domain/models/yatra_story_model.dart';
import '../../domain/repositories/community_repository.dart';

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  final supabase = ref.watch(supabaseClientProvider);
  return CommunityRepositoryImpl(supabaseClient: supabase);
});

class CommunityState {
  final bool isLoading;
  final List<YatraStoryModel> stories;
  final String selectedDestination;
  final String selectedCategory;
  final String selectedMediaType; // 'all', 'photo', 'reel', 'snap'
  final String? errorMessage;
  final Set<String> likedStoryIds;

  const CommunityState({
    this.isLoading = false,
    this.stories = const [],
    this.selectedDestination = 'All',
    this.selectedCategory = 'all',
    this.selectedMediaType = 'all',
    this.errorMessage,
    this.likedStoryIds = const {},
  });

  CommunityState copyWith({
    bool? isLoading,
    List<YatraStoryModel>? stories,
    String? selectedDestination,
    String? selectedCategory,
    String? selectedMediaType,
    String? errorMessage,
    Set<String>? likedStoryIds,
  }) {
    return CommunityState(
      isLoading: isLoading ?? this.isLoading,
      stories: stories ?? this.stories,
      selectedDestination: selectedDestination ?? this.selectedDestination,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedMediaType: selectedMediaType ?? this.selectedMediaType,
      errorMessage: errorMessage,
      likedStoryIds: likedStoryIds ?? this.likedStoryIds,
    );
  }
}

final communityControllerProvider =
    NotifierProvider<CommunityController, CommunityState>(
  CommunityController.new,
);

class CommunityController extends Notifier<CommunityState> {
  late final CommunityRepository _repository;

  @override
  CommunityState build() {
    _repository = ref.watch(communityRepositoryProvider);
    Future.microtask(() => loadStories());
    return const CommunityState();
  }

  Future<void> loadStories() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final stories = await _repository.getStories(
        destination: state.selectedDestination,
        category: state.selectedCategory,
        mediaType: state.selectedMediaType,
      );
      state = state.copyWith(isLoading: false, stories: stories);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load sacred stories: ${e.toString()}',
      );
    }
  }

  void filterByDestination(String destination) {
    state = state.copyWith(selectedDestination: destination);
    loadStories();
  }

  void filterByCategory(String category) {
    state = state.copyWith(selectedCategory: category);
    loadStories();
  }

  void filterByMediaType(String mediaType) {
    state = state.copyWith(selectedMediaType: mediaType);
    loadStories();
  }

  Future<bool> submitStory({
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
    try {
      final newStory = await _repository.createStory(
        title: title,
        destination: destination,
        attractionId: attractionId,
        category: category,
        mediaType: mediaType,
        content: content,
        rating: rating,
        photoUrl: photoUrl,
        photoCaption: photoCaption,
        videoUrl: videoUrl,
        reelAudioTitle: reelAudioTitle,
        authorName: authorName,
        authorCity: authorCity,
      );
      state = state.copyWith(
        stories: [newStory, ...state.stories],
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to submit yatra story: ${e.toString()}',
      );
      return false;
    }
  }

  Future<bool> submitDarshanPhoto({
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
    try {
      final newStory = await _repository.uploadDarshanPhoto(
        destination: destination,
        attractionId: attractionId,
        photoUrl: photoUrl,
        caption: caption,
        mediaType: mediaType,
        videoUrl: videoUrl,
        reelAudioTitle: reelAudioTitle,
        darshanTip: darshanTip,
        authorName: authorName,
      );
      state = state.copyWith(
        stories: [newStory, ...state.stories],
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'Failed to upload darshan photo: ${e.toString()}',
      );
      return false;
    }
  }

  void toggleLike(String storyId) {
    final updatedLikes = Set<String>.from(state.likedStoryIds);
    final isLiked = updatedLikes.contains(storyId);
    if (isLiked) {
      updatedLikes.remove(storyId);
    } else {
      updatedLikes.add(storyId);
      _repository.likeStory(storyId);
    }

    final updatedStories = state.stories.map((story) {
      if (story.id == storyId) {
        return story.copyWith(
          likesCount: isLiked ? story.likesCount - 1 : story.likesCount + 1,
        );
      }
      return story;
    }).toList();

    state = state.copyWith(
      likedStoryIds: updatedLikes,
      stories: updatedStories,
    );
  }

  Future<void> addComment({
    required String storyId,
    required String authorName,
    required String text,
  }) async {
    final comment = await _repository.addComment(
      storyId: storyId,
      authorName: authorName,
      text: text,
    );

    final updatedStories = state.stories.map((story) {
      if (story.id == storyId) {
        return story.copyWith(
          comments: [...story.comments, comment],
        );
      }
      return story;
    }).toList();

    state = state.copyWith(stories: updatedStories);
  }

  /// Imports synced YouTube Shorts (<= 2 min) and long videos (> 2 min) into
  /// the community feed, deduplicating by video URL.
  Future<int> importSyncedYoutubeVideos(List<SyncedYoutubeItem> items) async {
    final existingUrls = state.stories
        .map((s) => s.videoUrl?.trim())
        .whereType<String>()
        .toSet();

    int added = 0;
    for (final item in items) {
      if (item.videoUrl.isEmpty || existingUrls.contains(item.videoUrl)) {
        continue;
      }
      final created = await _repository.uploadDarshanPhoto(
        destination: item.defaultDestination,
        photoUrl: item.thumbnailUrl,
        caption: item.title,
        mediaType: 'reel',
        videoUrl: item.videoUrl,
        darshanTip:
            item.description.isNotEmpty ? item.description : item.title,
        authorName: item.channelTitle,
      );
      state = state.copyWith(stories: [created, ...state.stories]);
      existingUrls.add(item.videoUrl);
      added++;
    }
    return added;
  }
}
