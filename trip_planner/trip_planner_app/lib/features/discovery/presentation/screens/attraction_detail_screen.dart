import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../community/domain/models/yatra_story_model.dart';
import '../../../community/presentation/controllers/community_controller.dart';
import '../../../community/presentation/widgets/reel_player_sheet.dart';
import '../../data/repositories/discovery_repository_impl.dart';
import '../../domain/models/attraction_model.dart';
import '../widgets/crowd_report_dialog.dart';

class AttractionDetailScreen extends ConsumerStatefulWidget {
  final String attractionId;

  const AttractionDetailScreen({super.key, required this.attractionId});

  @override
  ConsumerState<AttractionDetailScreen> createState() =>
      _AttractionDetailScreenState();
}

class _AttractionDetailScreenState
    extends ConsumerState<AttractionDetailScreen> {
  AttractionModel? _attraction;
  List<YatraStoryModel> _relatedStories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAttraction();
  }

  Future<void> _loadAttraction() async {
    final repo = ref.read(discoveryRepositoryProvider);
    final communityRepo = ref.read(communityRepositoryProvider);

    final attraction = await repo.getAttractionById(widget.attractionId);
    List<YatraStoryModel> stories = [];
    if (attraction != null) {
      try {
        stories = await communityRepo.getStories(
          destination: attraction.nameEn,
          attractionId: attraction.id,
        );
        if (stories.isEmpty) {
          stories = await communityRepo.getStories(
            destination: attraction.destinationId == 'dest-001'
                ? 'Mount Abu'
                : attraction.destinationId == 'dest-002'
                ? 'Ambaji'
                : 'All',
          );
        }
      } catch (_) {
        stories = [];
      }
    }

    if (mounted) {
      setState(() {
        _attraction = attraction;
        _relatedStories = stories;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentLang = Localizations.localeOf(context).languageCode;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_attraction == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.place_outlined,
                size: 48,
                color: AppColors.subtleGrey,
              ),
              const SizedBox(height: 12),
              Text(l10n.emptyState),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Back'),
              ),
            ],
          ),
        ),
      );
    }

    final attraction = _attraction!;
    final title = attraction.localizedName(currentLang);
    final description = attraction.localizedDescription(currentLang);
    final dressCode = attraction.localizedDressCode(currentLang);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // 1. Hero Image App Bar
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            leading: CircleAvatar(
              backgroundColor: Colors.black45,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => context.pop(),
              ),
            ),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12.0),
                child: CircleAvatar(
                  backgroundColor: Colors.black45,
                  child: LanguageSelector(isCompact: true),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      color: Colors.black87,
                      blurRadius: 8,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  attraction.heroImageUrl != null &&
                          attraction.heroImageUrl!.isNotEmpty
                      ? Image.network(
                          attraction.heroImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _buildHeaderPlaceholder(),
                        )
                      : _buildHeaderPlaceholder(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withAlpha(100),
                          Colors.transparent,
                          Colors.black.withAlpha(180),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Main Content Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Category tag & Entry Fee
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.saffronPrimary.withAlpha(25),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.saffronPrimary,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          attraction.category.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.saffronPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.peacockTeal.withAlpha(20),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          attraction.entryFeeInr > 0
                              ? '₹${attraction.entryFeeInr.toStringAsFixed(0)} ${l10n.entryFee}'
                              : l10n.freeEntry,
                          style: const TextStyle(
                            color: AppColors.peacockTeal,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Description
                  if (description != null && description.isNotEmpty) ...[
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // 3. Elder & Accessibility Support Card
                  Card(
                    elevation: 0,
                    color: AppColors.templeStoneSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(
                        color: AppColors.stoneBorder,
                        width: 1,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.elderly_rounded,
                                color: AppColors.saffronPrimary,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n.elderAccessibility,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkSlate,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildAccessibilityRow(
                            icon: Icons.stairs_rounded,
                            title: '${attraction.stepCount} Steps',
                            subtitle: attraction.stepCount == 0
                                ? 'Flat gradient walk. Very easy for seniors.'
                                : attraction.stepCount > 100
                                ? l10n.stepCountAlert(attraction.stepCount)
                                : 'Moderate stairs with side handrails.',
                            isHighlight: attraction.stepCount > 100,
                          ),
                          const Divider(
                            height: 16,
                            color: AppColors.stoneBorder,
                          ),
                          _buildAccessibilityRow(
                            icon: Icons.accessible_rounded,
                            title: l10n.wheelchairAccessible,
                            subtitle: attraction.wheelchairAccessible
                                ? 'Ramps & designated level pathways available.'
                                : 'Stairs present; wheelchair access limited.',
                            isPositive: attraction.wheelchairAccessible,
                          ),
                          if (attraction.ropewayAvailable) ...[
                            const Divider(
                              height: 16,
                              color: AppColors.stoneBorder,
                            ),
                            _buildAccessibilityRow(
                              icon: Icons.cable_rounded,
                              title: l10n.ropewayAvailable,
                              subtitle: 'Direct aerial passenger ropeway connects the foothills to the summit shrine.',
                              isPositive: true,
                            ),
                          ],
                          if (attraction.doliAvailable) ...[
                            const Divider(
                              height: 16,
                              color: AppColors.stoneBorder,
                            ),
                            _buildAccessibilityRow(
                              icon: Icons.airline_seat_recline_extra_rounded,
                              title: l10n.doliAvailable,
                              subtitle: 'Authorized palanquin porters available at base for elderly pilgrims.',
                              isPositive: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 3.5 Live Darshan Wait Time & Crowd Reporting
                  Card(
                    elevation: 0,
                    color: const Color(0xFFFEF3C7).withAlpha(120),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(
                        color: Color(0xFFFDE68A),
                        width: 1.5,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.people_alt_rounded,
                            color: AppColors.saffronPrimary,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Live Darshan Queue: ~20m Wait',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.darkSlate,
                                  ),
                                ),
                                Text(
                                  'Moderate crowd reported by fellow pilgrims',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.saffronPrimary,
                              side: const BorderSide(color: AppColors.saffronPrimary),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              showDialog<void>(
                                context: context,
                                builder: (_) => CrowdReportDialog(attraction: attraction),
                              );
                            },
                            child: const Text('Report'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 4. Verified Aarti & Darshan Schedule
                  if (attraction.darshanTimings.isNotEmpty) ...[
                    Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(
                          color: AppColors.stoneBorder,
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.wb_sunny_rounded,
                                  color: AppColors.aartiAmber,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.darshanTimings,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkSlate,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...attraction.darshanTimings.map((timing) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.templeStoneSurface,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.saffronPrimary,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        timing.time,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            timing.localizedName(currentLang),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: AppColors.darkSlate,
                                            ),
                                          ),
                                          if (timing.descriptionEn != null &&
                                              timing.descriptionEn!.isNotEmpty)
                                            Text(
                                              timing.descriptionEn!,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: AppColors.subtleGrey,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // 5. Dress Code & Photography Rules
                  if (dressCode != null ||
                      attraction.photographyRulesEn != null) ...[
                    Card(
                      elevation: 0,
                      color: AppColors.peacockTeal.withAlpha(12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: AppColors.peacockTeal.withAlpha(60),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  color: AppColors.peacockTeal,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.dressCodeTitle,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkSlate,
                                  ),
                                ),
                              ],
                            ),
                            if (dressCode != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                dressCode,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: AppColors.darkSlate,
                                ),
                              ),
                            ],
                            if (attraction.photographyRulesEn != null) ...[
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.no_photography_rounded,
                                    size: 16,
                                    color: AppColors.errorRed,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      attraction.photographyRulesEn!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.errorRed,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // 6. Devotee Reels, Snaps & Stories Showcase
                  _buildCommunityMediaShowcase(context, attraction),
                  const SizedBox(height: 24),

                  // 7. Action Buttons: Directions & Official Portal Booking
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'GPS Coordinates: ${attraction.latitude}, ${attraction.longitude}',
                                ),
                                backgroundColor: AppColors.peacockTeal,
                              ),
                            );
                          },
                          icon: const Icon(Icons.directions_rounded),
                          label: Text(l10n.getDirections),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.peacockTeal,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (attraction.officialPortalUrl != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Official Trust Portal: ${attraction.officialPortalUrl}',
                                  ),
                                  backgroundColor: AppColors.saffronPrimary,
                                ),
                              );
                            },
                            icon: const Icon(Icons.launch_rounded),
                            label: Text(
                              l10n.officialPassBook,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.saffronPrimary,
                              side: const BorderSide(
                                color: AppColors.saffronPrimary,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommunityMediaShowcase(BuildContext context, AttractionModel attraction) {
    final relatedReels = _relatedStories
        .where((s) => s.mediaType == 'reel' || s.mediaType == 'snap')
        .toList();
    final relatedPosts = _relatedStories
        .where((s) => s.mediaType == 'photo' || s.mediaType == 'story')
        .toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.saffronPrimary.withAlpha(15),
            AppColors.peacockTeal.withAlpha(15),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.saffronPrimary.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.video_library_rounded,
                color: AppColors.saffronPrimary,
                size: 22,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Devotee Reels & Sacred Snaps',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.darkSlate,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  '/community/upload-photo?dest=${Uri.encodeComponent(attraction.nameEn)}',
                ),
                icon: const Icon(Icons.add_a_photo_rounded, size: 14),
                label: const Text(
                  'Add Reel',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  visualDensity: VisualDensity.compact,
                  side: const BorderSide(color: AppColors.saffronPrimary),
                  foregroundColor: AppColors.saffronPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Short video moments, Instagram-style darshan reels, and community stories uploaded at this shrine.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.subtleGrey,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),

          // Horizontal Reels Cards
          if (relatedReels.isNotEmpty) ...[
            SizedBox(
              height: 150,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: relatedReels.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (ctx, index) {
                  final reel = relatedReels[index];
                  return InkWell(
                    onTap: () {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (c) => ReelPlayerSheet(
                          story: reel,
                          onAddComment: (storyId, authorName, text) {
                            ref.read(communityControllerProvider.notifier).addComment(
                                  storyId: storyId,
                                  authorName: authorName,
                                  text: text,
                                );
                          },
                          onLikeToggle: () {
                            ref.read(communityControllerProvider.notifier).toggleLike(reel.id);
                          },
                        ),
                      );
                    },
                    child: Container(
                      width: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withAlpha(25),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (reel.photoUrl != null)
                            Image.network(
                              reel.photoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) =>
                                  Container(color: Colors.black87),
                            )
                          else
                            Container(color: Colors.black87),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withAlpha(220),
                                ],
                              ),
                            ),
                          ),
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          Positioned(
                            top: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: reel.mediaType == 'reel'
                                    ? Colors.redAccent
                                    : AppColors.peacockTeal,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                reel.mediaType.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 6,
                            left: 6,
                            right: 6,
                            child: Text(
                              reel.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Related Written Posts / Reviews
          if (relatedPosts.isNotEmpty) ...[
            const Text(
              'Yatri Reviews & Tips:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.darkSlate,
              ),
            ),
            const SizedBox(height: 6),
            ...relatedPosts.map((post) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: AppColors.saffronPrimary.withAlpha(30),
                      child: Text(
                        post.authorName.isNotEmpty
                            ? post.authorName[0].toUpperCase()
                            : 'Y',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.saffronPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                post.authorName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: AppColors.marigoldSecondary,
                                  ),
                                  Text(
                                    '${post.rating}.0',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            post.content,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF444444),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildAccessibilityRow({
    required IconData icon,
    required String title,
    required String subtitle,
    bool isHighlight = false,
    bool isPositive = true,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: isHighlight
              ? AppColors.saffronPrimary
              : isPositive
              ? AppColors.satvikGreen
              : AppColors.subtleGrey,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isHighlight
                      ? AppColors.saffronPrimary
                      : AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.subtleGrey,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderPlaceholder() {
    return Container(
      color: AppColors.templeStoneSurface,
      alignment: Alignment.center,
      child: const Icon(
        Icons.temple_hindu_rounded,
        size: 64,
        color: AppColors.subtleGrey,
      ),
    );
  }
}
