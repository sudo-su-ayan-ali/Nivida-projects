import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/media_url_helper.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../community/presentation/controllers/community_controller.dart';
import '../../domain/models/yatra_vlog_model.dart';
import '../controllers/discovery_controller.dart';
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
          SliverAppBar(
            floating: true,
            snap: true,
            automaticallyImplyLeading: false,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0.5,
            toolbarHeight: _showFilters ? 200 : 72,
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

          // 3. Results Count Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: Text(
                '${filteredVlogs.length} Creator Vlogs & Yatra Documentaries',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.subtleGrey,
                ),
              ),
            ),
          ),

          // 4. YouTube-style Creator Vlogs Feed
          if (filteredVlogs.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.ondemand_video_rounded,
                        size: 56,
                        color: AppColors.saffronPrimary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        state.searchQuery.isNotEmpty
                            ? 'No vlogs found for "${state.searchQuery}"'
                            : l10n.emptyState,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkSlate,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final vlog = filteredVlogs[index];
                    return _buildYoutubeVlogCard(context, vlog);
                  },
                  childCount: filteredVlogs.length,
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

  Widget _buildYoutubeVlogCard(BuildContext context, YatraVlogModel vlog) {
    return InkWell(
      onTap: () => _openVlogSheet(context, vlog),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 16:9 Widescreen Thumbnail with Duration Pill
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    vlog.thumbnailUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.templeStoneSurface,
                      child: const Icon(Icons.ondemand_video_rounded,
                          size: 48, color: AppColors.subtleGrey),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(205),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        vlog.duration,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Creator Avatar + Title + Metadata
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.saffronPrimary.withAlpha(30),
                    child: Text(
                      vlog.creatorAvatarInitial,
                      style: const TextStyle(
                        color: AppColors.saffronPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vlog.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.darkSlate,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${vlog.creatorName} • ${vlog.viewsLabel} • ${vlog.publishedAgo} • ${vlog.destinationName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.subtleGrey,
                                ),
                              ),
                            ),
                            if (vlog.isVerifiedCreator) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.check_circle_rounded,
                                  size: 13, color: AppColors.subtleGrey),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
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
