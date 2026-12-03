import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../controllers/discovery_controller.dart';
import '../widgets/attraction_card.dart';

class DiscoveryScreen extends ConsumerStatefulWidget {
  final bool showAppBar;

  const DiscoveryScreen({super.key, this.showAppBar = true});

  @override
  ConsumerState<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends ConsumerState<DiscoveryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showFilters = false;

  @override
  void dispose() {
    _searchController.dispose();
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

    // YouTube-style Places & Attractions feed with floating/snapping search & filter bar
    final placesView = RefreshIndicator(
      onRefresh: () => controller.refresh(),
      color: AppColors.saffronPrimary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            automaticallyImplyLeading: false,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0.5,
            toolbarHeight: _showFilters ? 176 : 68,
            flexibleSpace: FlexibleSpaceBar(
              background: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 1. Search Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_searchController.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  controller.setSearchQuery('');
                                },
                              ),
                            IconButton(
                              tooltip: 'Filter Circuits & Categories',
                              icon: Icon(
                                _showFilters
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.tune_rounded,
                                color: (_showFilters ||
                                        state.selectedDestinationId != null ||
                                        state.selectedCategory != null)
                                    ? AppColors.saffronPrimary
                                    : AppColors.subtleGrey,
                              ),
                              onPressed: () {
                                setState(() => _showFilters = !_showFilters);
                              },
                            ),
                          ],
                        ),
                        filled: true,
                        fillColor: AppColors.templeStoneSurface,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppColors.stoneBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: AppColors.stoneBorder),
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

                  // 2. Dropdown Filter Panel (Circuits & Categories)
                  if (_showFilters)
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      padding: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.templeStoneSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.stoneBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ChoiceChip(
                                  label: Text(l10n.allCircuits),
                                  selected:
                                      state.selectedDestinationId == null,
                                  onSelected: (selected) {
                                    if (selected) {
                                      controller.selectDestination(null);
                                    }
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
                                  final isSelected =
                                      state.selectedDestinationId == dest.id;
                                  final label =
                                      '${dest.localizedName(currentLang)} (${dest.state})';
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8.0),
                                    child: ChoiceChip(
                                      label: Text(label),
                                      selected: isSelected,
                                      onSelected: (selected) {
                                        controller.selectDestination(
                                            selected ? dest.id : null);
                                      },
                                      selectedColor: AppColors.saffronPrimary,
                                      labelStyle: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : AppColors.darkSlate,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: categories.map((cat) {
                                final catKey = cat['key'] as String?;
                                final isSelected =
                                    state.selectedCategory == catKey;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: FilterChip(
                                    avatar: Icon(
                                      cat['icon'] as IconData,
                                      size: 16,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.peacockTeal,
                                    ),
                                    label: Text(cat['label'] as String),
                                    selected: isSelected,
                                    onSelected: (selected) {
                                      controller.selectCategory(
                                          selected ? catKey : null);
                                    },
                                    selectedColor: AppColors.peacockTeal,
                                    checkmarkColor: Colors.white,
                                    labelStyle: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.darkSlate,
                                      fontWeight: FontWeight.w500,
                                      fontSize: 12,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // 3. Results Count Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: Text(
                l10n.attractionsCount(state.filteredAttractions.length),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.subtleGrey,
                ),
              ),
            ),
          ),

          // 4. Attractions Feed (Loading / Error / Empty / List)
          if (state.isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.errorMessage != null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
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
              ),
            )
          else if (state.filteredAttractions.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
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
                          style: TextStyle(
                              fontSize: 13, color: AppColors.subtleGrey),
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.saffronPrimary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: state.isLiveSearching
                              ? null
                              : () => controller
                                  .searchPanIndiaLive(state.searchQuery),
                          icon: state.isLiveSearching
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.travel_explore_rounded,
                                  size: 20),
                          label: Text(
                            state.isLiveSearching
                                ? 'Searching India...'
                                : 'Search Across India with Google',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final attraction = state.filteredAttractions[index];
                    final isBookmarked =
                        state.bookmarkedIds.contains(attraction.id);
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
                  childCount: state.filteredAttractions.length,
                ),
              ),
            ),
        ],
      ),
    );

    if (!widget.showAppBar) {
      return placesView;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.exploreTab,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: LanguageSelector(),
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(child: placesView),
        ],
      ),
    );
  }
}
