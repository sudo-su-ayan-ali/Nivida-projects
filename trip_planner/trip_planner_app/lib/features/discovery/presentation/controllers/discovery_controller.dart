import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/discovery_repository_impl.dart';
import '../../domain/models/attraction_model.dart';
import '../../domain/models/destination_model.dart';
import '../../domain/repositories/discovery_repository.dart';

@immutable
class DiscoveryState {
  final List<DestinationModel> destinations;
  final List<AttractionModel> attractions;
  final String? selectedDestinationId;
  final String? selectedCategory;
  final String searchQuery;
  final bool isLoading;
  final bool isLiveSearching;
  final String? errorMessage;
  final Set<String> bookmarkedIds;

  const DiscoveryState({
    this.destinations = const [],
    this.attractions = const [],
    this.selectedDestinationId,
    this.selectedCategory,
    this.searchQuery = '',
    this.isLoading = false,
    this.isLiveSearching = false,
    this.errorMessage,
    this.bookmarkedIds = const {},
  });

  List<AttractionModel> get filteredAttractions {
    return attractions.where((a) {
      // 1. Destination circuit filter
      if (selectedDestinationId != null &&
          selectedDestinationId!.isNotEmpty &&
          a.destinationId != selectedDestinationId) {
        return false;
      }

      // 2. Category filter
      if (selectedCategory != null &&
          selectedCategory!.isNotEmpty &&
          a.category != selectedCategory) {
        return false;
      }

      // 3. Vernacular Search query
      if (searchQuery.trim().isNotEmpty) {
        final query = searchQuery.trim().toLowerCase();
        final matchesEn = a.nameEn.toLowerCase().contains(query);
        final matchesHi = a.nameHi.toLowerCase().contains(query);
        final matchesGu = a.nameGu.toLowerCase().contains(query);
        final matchesDescEn =
            a.descriptionEn?.toLowerCase().contains(query) ?? false;
        final matchesDescHi =
            a.descriptionHi?.toLowerCase().contains(query) ?? false;
        final matchesDescGu =
            a.descriptionGu?.toLowerCase().contains(query) ?? false;

        if (!matchesEn &&
            !matchesHi &&
            !matchesGu &&
            !matchesDescEn &&
            !matchesDescHi &&
            !matchesDescGu) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  DiscoveryState copyWith({
    List<DestinationModel>? destinations,
    List<AttractionModel>? attractions,
    String? Function()? selectedDestinationId,
    String? Function()? selectedCategory,
    String? searchQuery,
    bool? isLoading,
    bool? isLiveSearching,
    String? Function()? errorMessage,
    Set<String>? bookmarkedIds,
  }) {
    return DiscoveryState(
      destinations: destinations ?? this.destinations,
      attractions: attractions ?? this.attractions,
      selectedDestinationId: selectedDestinationId != null
          ? selectedDestinationId()
          : this.selectedDestinationId,
      selectedCategory: selectedCategory != null
          ? selectedCategory()
          : this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      isLiveSearching: isLiveSearching ?? this.isLiveSearching,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      bookmarkedIds: bookmarkedIds ?? this.bookmarkedIds,
    );
  }
}

final discoveryControllerProvider =
    NotifierProvider<DiscoveryController, DiscoveryState>(
      DiscoveryController.new,
    );

class DiscoveryController extends Notifier<DiscoveryState> {
  late final DiscoveryRepository _repository;

  @override
  DiscoveryState build() {
    _repository = ref.watch(discoveryRepositoryProvider);
    // Initial fetch in background after build
    Future.microtask(() => loadInitialData());
    return const DiscoveryState(isLoading: true);
  }

  Future<void> loadInitialData() async {
    state = state.copyWith(isLoading: true, errorMessage: () => null);
    try {
      final destinations = await _repository.getDestinations();
      final attractions = await _repository.getAttractions();

      state = state.copyWith(
        destinations: destinations,
        attractions: attractions,
        isLoading: false,
        errorMessage: () => null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: () => e.toString(),
      );
    }
  }

  void selectDestination(String? destinationId) {
    state = state.copyWith(selectedDestinationId: () => destinationId);
  }

  void selectCategory(String? category) {
    state = state.copyWith(selectedCategory: () => category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleBookmark(String attractionId) {
    final current = Set<String>.from(state.bookmarkedIds);
    if (current.contains(attractionId)) {
      current.remove(attractionId);
    } else {
      current.add(attractionId);
    }
    state = state.copyWith(bookmarkedIds: current);
  }

  Future<void> searchPanIndiaLive(String query) async {
    if (query.trim().isEmpty) return;
    state = state.copyWith(isLiveSearching: true);
    try {
      final liveResults = await _repository.searchPanIndiaLive(query);
      if (liveResults.isNotEmpty) {
        // Prepend live results into attractions list without duplicates
        final existingIds = state.attractions.map((a) => a.id).toSet();
        final newItems = liveResults.where((a) => !existingIds.contains(a.id)).toList();
        state = state.copyWith(
          attractions: [...newItems, ...state.attractions],
          isLiveSearching: false,
        );
      } else {
        state = state.copyWith(isLiveSearching: false);
      }
    } catch (_) {
      state = state.copyWith(isLiveSearching: false);
    }
  }

  Future<void> refresh() async {
    await loadInitialData();
  }
}
