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

    final content = Column(
      children: [
        const OfflineBanner(),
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
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.search_off_rounded,
                        size: 56,
                        color: AppColors.subtleGrey,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.emptyState,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.subtleGrey,
                        ),
                      ),
                    ],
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
                      return AttractionCard(
                        attraction: attraction,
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

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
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
      ),
      body: content,
    );
  }
}
