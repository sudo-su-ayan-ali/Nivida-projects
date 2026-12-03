import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../domain/models/yatra_vlog_model.dart';
import '../controllers/discovery_controller.dart';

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

    final filteredVlogs = YatraVlogModel.curatedVlogs.where((vlog) {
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: AppColors.stoneBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(vlog.thumbnailUrl, fit: BoxFit.cover),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.play_arrow_rounded,
                                color: Colors.white, size: 40),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  vlog.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlate,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${vlog.creatorName} • ${vlog.viewsLabel} • ${vlog.duration} • ${vlog.destinationName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.subtleGrey,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  vlog.description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.darkSlate,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final uri = Uri.parse(vlog.youtubeUrl);
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    },
                    icon: const Icon(Icons.play_circle_fill_rounded),
                    label: const Text(
                      'Watch Full Video on YouTube',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
