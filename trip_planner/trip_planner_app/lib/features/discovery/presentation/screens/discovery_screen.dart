import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/platform_sync_service.dart';
import '../../../../core/utils/media_url_helper.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../community/domain/models/yatra_story_model.dart';
import '../../../community/presentation/controllers/community_controller.dart';
import '../../../community/presentation/screens/vertical_reels_viewer_screen.dart';
import '../../../social/data/services/social_profile_service.dart';
import '../../../social/presentation/screens/public_profile_screen.dart';
import '../../domain/models/attraction_model.dart';
import '../../domain/models/yatra_vlog_model.dart';
import '../controllers/discovery_controller.dart';
import 'attraction_detail_screen.dart';
import 'vlog_player_screen.dart';
import 'youtube_library_screen.dart';

class DiscoveryScreen extends ConsumerStatefulWidget {
  final bool showAppBar;

  const DiscoveryScreen({super.key, this.showAppBar = true});

  @override
  ConsumerState<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends ConsumerState<DiscoveryScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _showFilters = false;
  int _exploreTypeIndex = 0; // 0=All, 1=Reels & Shorts, 2=YT Vlogs, 3=Places
  List<PublicCreatorProfile> _accountResults = [];
  bool _isSearchingAccounts = false;

  Future<void> _searchAccounts(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      if (mounted) {
        setState(() {
          _accountResults = [];
          _isSearchingAccounts = false;
        });
      }
      return;
    }
    setState(() => _isSearchingAccounts = true);
    final res = await SocialProfileService.searchAccounts(trimmed);
    if (!mounted) return;
    setState(() {
      _accountResults = res;
      _isSearchingAccounts = false;
    });
  }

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

    final selectedDestName = state.selectedDestinationId == null
        ? null
        : state.destinations
            .where((d) => d.id == state.selectedDestinationId)
            .map((d) => d.localizedName('en').toLowerCase())
            .firstOrNull;

    final communityStories = ref.watch(communityControllerProvider).stories;
    final filteredStories = communityStories.where((s) {
      if (selectedDestName != null &&
          !s.targetDestination.toLowerCase().contains(selectedDestName) &&
          !selectedDestName.contains(s.targetDestination.toLowerCase())) {
        return false;
      }
      if (state.searchQuery.isNotEmpty) {
        final q = state.searchQuery.toLowerCase();
        return s.title.toLowerCase().contains(q) ||
            s.targetDestination.toLowerCase().contains(q) ||
            s.authorName.toLowerCase().contains(q) ||
            s.content.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final userYouTubeVlogs = communityStories
        .where((s) {
          final resolved = MediaUrlHelper.resolveMediaUrls(
            rawVideoUrl: s.videoUrl,
            rawPhotoUrl: s.photoUrl,
            isReel: s.mediaType == 'reel',
          );
          return MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl);
        })
        .map((s) {
          final resolved = MediaUrlHelper.resolveMediaUrls(
            rawVideoUrl: s.videoUrl,
            rawPhotoUrl: s.photoUrl,
            isReel: s.mediaType == 'reel',
          );
          return YatraVlogModel(
            id: 'yt-${s.id}',
            title: s.title,
            creatorName: s.authorName,
            creatorAvatarInitial: s.authorName.isNotEmpty
                ? s.authorName[0].toUpperCase()
                : 'Y',
            destinationName: s.targetDestination,
            category: 'temple',
            duration: 'YouTube',
            viewsLabel: '${s.viewsCount} views',
            publishedAgo: 'Just now',
            thumbnailUrl: resolved.photoUrl ??
                'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=800&q=80',
            youtubeUrl: resolved.videoUrl!,
            description: s.content,
          );
        })
        .toList();

    final allVlogs = [...userYouTubeVlogs, ...YatraVlogModel.curatedVlogs];

    final filteredVlogs = allVlogs.where((vlog) {
      if (state.selectedCategory != null &&
          vlog.category != state.selectedCategory) {
        return false;
      }
      if (selectedDestName != null &&
          !vlog.destinationName.toLowerCase().contains(selectedDestName) &&
          !selectedDestName.contains(vlog.destinationName.toLowerCase())) {
        return false;
      }
      if (state.searchQuery.isNotEmpty) {
        final q = state.searchQuery.toLowerCase();
        return vlog.title.toLowerCase().contains(q) ||
            vlog.destinationName.toLowerCase().contains(q) ||
            vlog.creatorName.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    // YouTube-style Places & Creator Vlogs feed with floating/snapping search & filter bar
    final placesView = RefreshIndicator(
      onRefresh: () => controller.refresh(),
      color: AppColors.saffronPrimary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          const SliverToBoxAdapter(
            child: SponsoredAdBannerCard(placement: 'explore'),
          ),
          SliverAppBar(
            floating: true,
            snap: true,
            primary: !widget.showAppBar,
            automaticallyImplyLeading: false,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0.5,
            toolbarHeight: _showFilters ? 208 : 74,
            flexibleSpace: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                  // 1. Search Bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) {
                        controller.setSearchQuery(val);
                        _searchAccounts(val);
                      },
                      decoration: InputDecoration(
                        hintText: 'Search @accounts, reels, vlogs, places...',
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
                                  _searchAccounts('');
                                },
                              ),
                            IconButton(
                              tooltip: 'Playlists, Live & Watch Later',
                              icon: const Icon(
                                Icons.video_library_rounded,
                                color: AppColors.saffronPrimary,
                              ),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const YoutubeLibraryScreen(),
                                  ),
                                );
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
          ),

          // 3. Instagram Explore Filter Chips (All, Reels & Shorts, YT Vlogs, Places)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                children: [
                  for (final entry in const [
                    (0, 'Explore All', Icons.grid_view_rounded),
                    (1, 'Reels & Shorts', Icons.play_circle_outline_rounded),
                    (2, 'YouTube Vlogs', Icons.ondemand_video_rounded),
                    (3, 'Places', Icons.temple_hindu_rounded),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        avatar: Icon(
                          entry.$3,
                          size: 16,
                          color: _exploreTypeIndex == entry.$1
                              ? Colors.white
                              : AppColors.saffronPrimary,
                        ),
                        label: Text(entry.$2),
                        selected: _exploreTypeIndex == entry.$1,
                        selectedColor: AppColors.saffronPrimary,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _exploreTypeIndex == entry.$1
                              ? Colors.white
                              : AppColors.darkSlate,
                        ),
                        onSelected: (_) =>
                            setState(() => _exploreTypeIndex = entry.$1),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // 4. Instagram-style Account Search Results (when searching)
          if (_searchController.text.trim().isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  children: [
                    const Text(
                      'Accounts',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_isSearchingAccounts)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
              ),
            ),
            if (_accountResults.isNotEmpty)
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: _accountResults.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final acc = _accountResults[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PublicProfileScreen(
                                userId: acc.id,
                                fallbackName: acc.fullName,
                                initialProfile: acc,
                              ),
                            ),
                          );
                        },
                        child: SizedBox(
                          width: 72,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor:
                                    AppColors.saffronPrimary.withAlpha(28),
                                backgroundImage: acc.avatarUrl?.isNotEmpty == true
                                    ? NetworkImage(acc.avatarUrl!)
                                    : null,
                                child: acc.avatarUrl == null ||
                                        acc.avatarUrl!.isEmpty
                                    ? Text(
                                        acc.fullName[0].toUpperCase(),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.saffronPrimary,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                acc.handle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.darkSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],

          // 5. Instagram Explore 3-Column Visual Grid (mixing Reels, YT Vlogs, & Places)
          ..._buildExploreGridSlivers(
            context: context,
            stories: filteredStories,
            vlogs: filteredVlogs,
            attractions: state.filteredAttractions,
            emptyText: l10n.emptyState,
            searchQuery: state.searchQuery,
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

  List<Widget> _buildExploreGridSlivers({
    required BuildContext context,
    required List<YatraStoryModel> stories,
    required List<YatraVlogModel> vlogs,
    required List<AttractionModel> attractions,
    required String emptyText,
    required String searchQuery,
  }) {
    final tiles = <_ExploreTileData>[];

    if (_exploreTypeIndex == 0 || _exploreTypeIndex == 1) {
      final shortAndReelStories = stories.where((s) {
        final r = MediaUrlHelper.resolveMediaUrls(
          rawVideoUrl: s.videoUrl,
          rawPhotoUrl: s.photoUrl,
          isReel: s.mediaType == 'reel',
        );
        return !MediaUrlHelper.isLongYouTubeVideo(r.videoUrl);
      }).toList();

      for (final s in stories) {
        final resolved = MediaUrlHelper.resolveMediaUrls(
          rawVideoUrl: s.videoUrl,
          rawPhotoUrl: s.photoUrl,
          isReel: s.mediaType == 'reel',
        );
        final isLongYt = MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl);
        tiles.add(
          _ExploreTileData(
            title: s.title,
            subtitle: s.authorName,
            imageUrl: resolved.photoUrl ?? '',
            badge: isLongYt ? 'YT' : (s.mediaType == 'reel' ? 'REEL' : 'POST'),
            icon: resolved.videoUrl != null
                ? Icons.play_arrow_rounded
                : Icons.photo_rounded,
            onTap: () => _openStoryOrVlog(
              context,
              s,
              shortAndReelStories.isNotEmpty ? shortAndReelStories : stories,
            ),
          ),
        );
      }
    }

    if (_exploreTypeIndex == 0 || _exploreTypeIndex == 2) {
      for (final v in vlogs) {
        tiles.add(
          _ExploreTileData(
            title: v.title,
            subtitle: v.creatorName,
            imageUrl: v.thumbnailUrl,
            badge: v.duration,
            icon: Icons.ondemand_video_rounded,
            onTap: () => _openVlogSheet(context, v),
          ),
        );
      }
    }

    if (_exploreTypeIndex == 0 || _exploreTypeIndex == 3) {
      for (final a in attractions) {
        tiles.add(
          _ExploreTileData(
            title: a.nameEn,
            subtitle: a.category.toUpperCase(),
            imageUrl: a.heroImageUrl ?? '',
            badge: 'PLACE',
            icon: Icons.temple_hindu_rounded,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AttractionDetailScreen(attractionId: a.id),
                ),
              );
            },
          ),
        );
      }
    }

    if (tiles.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                searchQuery.isNotEmpty
                    ? 'No results found for "$searchQuery"'
                    : emptyText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.subtleGrey,
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 108),
        sliver: SliverGrid.builder(
          itemCount: tiles.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, index) {
            final tile = tiles[index];
            return GestureDetector(
              onTap: tile.onTap,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.templeStoneSurface,
                    child: tile.imageUrl.isNotEmpty
                        ? Image.network(
                            tile.imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.temple_hindu_rounded,
                              color: AppColors.subtleGrey,
                            ),
                          )
                        : const Icon(
                            Icons.play_circle_outline_rounded,
                            color: AppColors.saffronPrimary,
                            size: 32,
                          ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black54,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(tile.icon, color: Colors.white, size: 12),
                          const SizedBox(width: 2),
                          Text(
                            tile.badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    right: 6,
                    bottom: 6,
                    child: Text(
                      tile.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ];
  }

  void _openStoryOrVlog(
    BuildContext context,
    YatraStoryModel story,
    List<YatraStoryModel> reelList,
  ) {
    final resolved = MediaUrlHelper.resolveMediaUrls(
      rawVideoUrl: story.videoUrl,
      rawPhotoUrl: story.photoUrl,
      isReel: story.mediaType == 'reel',
    );
    if (MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl)) {
      _openVlogSheet(
        context,
        YatraVlogModel(
          id: 'yt-${story.id}',
          title: story.title,
          creatorName: story.authorName,
          creatorAvatarInitial:
              story.authorName.isNotEmpty ? story.authorName[0].toUpperCase() : 'Y',
          destinationName: story.targetDestination,
          category: story.category,
          duration: 'YouTube',
          viewsLabel: '${story.viewsCount} views',
          publishedAgo: 'Creator Upload',
          thumbnailUrl: resolved.photoUrl ?? '',
          youtubeUrl: resolved.videoUrl!,
          description: story.content,
        ),
      );
      return;
    }

    final tappedIndex = reelList.indexWhere((item) => item.id == story.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerticalReelsViewerScreen(
          stories: reelList,
          initialIndex: tappedIndex >= 0 ? tappedIndex : 0,
        ),
      ),
    );
  }

  void _openVlogSheet(BuildContext context, YatraVlogModel vlog) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VlogPlayerScreen(
          initialVlog: vlog,
          relatedVlogs: YatraVlogModel.curatedVlogs,
        ),
      ),
    );
  }
}

class _ExploreTileData {
  final String title;
  final String subtitle;
  final String imageUrl;
  final String badge;
  final IconData icon;
  final VoidCallback onTap;

  const _ExploreTileData({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.badge,
    required this.icon,
    required this.onTap,
  });
}
