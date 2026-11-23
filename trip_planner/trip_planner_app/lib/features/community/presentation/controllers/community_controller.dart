import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/networking/supabase_client.dart';
import '../../data/repositories/community_repository_impl.dart';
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
  final String? errorMessage;
  final Set<String> likedStoryIds;

  const CommunityState({
    this.isLoading = false,
    this.stories = const [],
    this.selectedDestination = 'All',
    this.selectedCategory = 'all',
    this.errorMessage,
    this.likedStoryIds = const {},
  });

  CommunityState copyWith({
    bool? isLoading,
    List<YatraStoryModel>? stories,
    String? selectedDestination,
    String? selectedCategory,
    String? errorMessage,
    Set<String>? likedStoryIds,
  }) {
    return CommunityState(
      isLoading: isLoading ?? this.isLoading,
      stories: stories ?? this.stories,
      selectedDestination: selectedDestination ?? this.selectedDestination,
      selectedCategory: selectedCategory ?? this.selectedCategory,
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

  Future<bool> submitStory({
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
    try {
      final newStory = await _repository.createStory(
        title: title,
        destination: destination,
        category: category,
        content: content,
        rating: rating,
        photoUrl: photoUrl,
        photoCaption: photoCaption,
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
    required String photoUrl,
    required String caption,
    String? darshanTip,
    String? authorName,
  }) async {
    try {
      final newStory = await _repository.uploadDarshanPhoto(
        destination: destination,
        photoUrl: photoUrl,
        caption: caption,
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
}
