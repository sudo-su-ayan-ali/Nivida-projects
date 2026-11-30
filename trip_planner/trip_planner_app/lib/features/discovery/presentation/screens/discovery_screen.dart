import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../community/presentation/screens/community_feed_screen.dart';
import '../controllers/discovery_controller.dart';
import '../widgets/attraction_card.dart';

class DiscoveryScreen extends ConsumerStatefulWidget {
  final bool showAppBar;

  const DiscoveryScreen({super.key, this.showAppBar = true});

  @override
  ConsumerState<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends ConsumerState<DiscoveryScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(discoveryControllerProvider);
    final controller = ref.read(discoveryControllerProvider.notifier);
    final currentLang = Localizations.localeOf(context).languageCode;

    final categories = [
      {
        'key': null,
        'label': l10n.categoryAll,
        'icon': Icons.all_inclusive_rounded,
      },
      {
        'key': 'temple',
        'label': l10n.categoryTemple,
        'icon': Icons.temple_hindu_rounded,
      },
      {
        'key': 'nature',
        'label': l10n.categoryNature,
        'icon': Icons.water_drop_rounded,
      },
      {
        'key': 'viewpoint',
        'label': l10n.categoryViewpoint,
        'icon': Icons.landscape_rounded,
      },
      {
        'key': 'heritage',
        'label': l10n.categoryHeritage,
        'icon': Icons.fort_rounded,
      },
    ];

    // Places & Attractions list view
    final placesView = Column(
      children: [
        // 1. Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (val) => controller.setSearchQuery(val),
            decoration: InputDecoration(
              hintText: l10n.searchAttractionsHint,
              hintStyle: const TextStyle(
                fontSize: 14,
                color: AppColors.subtleGrey,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.saffronPrimary,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        controller.setSearchQuery('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.templeStoneSurface,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.stoneBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.stoneBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.saffronPrimary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),

        // 2. Circuit Pills (All / Mount Abu / Ambaji)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              ChoiceChip(
                label: Text(l10n.allCircuits),
                selected: state.selectedDestinationId == null,
                onSelected: (selected) {
                  if (selected) controller.selectDestination(null);
                },
                selectedColor: AppColors.saffronPrimary,
                labelStyle: TextStyle(
                  color: state.selectedDestinationId == null
                      ? Colors.white
                      : AppColors.darkSlate,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 8),
              ...state.destinations.map((dest) {
                final isSelected = state.selectedDestinationId == dest.id;
                final label =
                    '${dest.localizedName(currentLang)} (${dest.state})';
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (selected) {
                      controller.selectDestination(selected ? dest.id : null);
                    },
                    selectedColor: AppColors.saffronPrimary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.darkSlate,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        // 3. Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: categories.map((cat) {
              final catKey = cat['key'] as String?;
              final isSelected = state.selectedCategory == catKey;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  avatar: Icon(
                    cat['icon'] as IconData,
                    size: 16,
                    color: isSelected ? Colors.white : AppColors.peacockTeal,
                  ),
                  label: Text(cat['label'] as String),
                  selected: isSelected,
                  onSelected: (selected) {
                    controller.selectCategory(selected ? catKey : null);
                  },
                  selectedColor: AppColors.peacockTeal,
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.darkSlate,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 4),

        // 4. Results Count Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.attractionsCount(state.filteredAttractions.length),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.subtleGrey,
                ),
              ),
            ],
          ),
        ),

        // 5. Attractions List with Pull-to-refresh
        Expanded(
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : state.errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: AppColors.errorRed,
                      ),
                      const SizedBox(height: 12),
                      Text(state.errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => controller.refresh(),
                        child: Text(l10n.retry),
                      ),
                    ],
                  ),
                )
              : state.filteredAttractions.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.travel_explore_rounded,
                          size: 56,
                          color: AppColors.peacockTeal,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          state.searchQuery.isNotEmpty
                              ? 'No local records found for "${state.searchQuery}"'
                              : l10n.emptyState,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkSlate,
                          ),
                        ),
                        if (state.searchQuery.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          const Text(
                            'Tap below to search across all of India using live Google intelligence.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: AppColors.subtleGrey),
                          ),
                          const SizedBox(height: 18),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.saffronPrimary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: state.isLiveSearching
                                ? null
                                : () => controller.searchPanIndiaLive(state.searchQuery),
                            icon: state.isLiveSearching
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.travel_explore_rounded, size: 20),
                            label: Text(
                              state.isLiveSearching ? 'Searching India...' : 'Search Across India with Google',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => controller.refresh(),
                  color: AppColors.saffronPrimary,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: state.filteredAttractions.length,
                    itemBuilder: (context, index) {
                      final attraction = state.filteredAttractions[index];
                      final isBookmarked = state.bookmarkedIds.contains(attraction.id);
                      return AttractionCard(
                        attraction: attraction,
                        isBookmarked: isBookmarked,
                        onBookmarkToggle: () {
                          controller.toggleBookmark(attraction.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isBookmarked
                                    ? 'Removed from your Yatra Plan'
                                    : 'Saved to your Yatra Plan! Access in planner.',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        onTap: () {
                          context.push('/attraction/${attraction.id}');
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );

    Widget bodyContent = Column(
      children: [
        if (widget.showAppBar) const OfflineBanner(),
        if (!widget.showAppBar) ...[
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColors.saffronPrimary,
              indicatorWeight: 3,
              labelColor: AppColors.saffronPrimary,
              unselectedLabelColor: AppColors.subtleGrey,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: const [
                Tab(
                  icon: Icon(Icons.place_rounded, size: 18),
                  text: 'Sacred Places',
                ),
                Tab(
                  icon: Icon(Icons.video_library_rounded, size: 18),
                  text: 'Community & Reels',
                ),
              ],
            ),
          ),
        ],
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              placesView,
              const CommunityFeedScreen(showAppBar: false),
            ],
          ),
        ),
      ],
    );

    if (!widget.showAppBar) {
      return Stack(
        children: [
          bodyContent,
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              backgroundColor: AppColors.saffronPrimary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_a_photo_rounded),
              label: const Text('Post Story / Reel', style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: () => context.push('/community/upload-photo'),
            ),
          ),
        ],
      );
    }

    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.exploreTab,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'View Pilgrimage Map',
            onPressed: () => context.push('/map'),
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: LanguageSelector(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.saffronPrimary,
          indicatorWeight: 3,
          labelColor: AppColors.saffronPrimary,
          unselectedLabelColor: AppColors.subtleGrey,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(
              icon: Icon(Icons.place_rounded, size: 18),
              text: 'Sacred Places',
            ),
            Tab(
              icon: Icon(Icons.video_library_rounded, size: 18),
              text: 'Community & Reels',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.saffronPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_a_photo_rounded),
        label: const Text('Post Story / Reel', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () => context.push('/community/upload-photo'),
      ),
      body: bodyContent,
    );

    return scaffold;
  }
}
