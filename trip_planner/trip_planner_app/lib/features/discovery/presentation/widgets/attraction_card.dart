import 'package:flutter/material.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../domain/models/attraction_model.dart';

class AttractionCard extends StatelessWidget {
  final AttractionModel attraction;
  final VoidCallback? onTap;
  final VoidCallback? onBookmarkToggle;
  final bool isBookmarked;

  const AttractionCard({
    super.key,
    required this.attraction,
    this.onTap,
    this.onBookmarkToggle,
    this.isBookmarked = false,
  });

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'temple':
        return Icons.temple_hindu_rounded;
      case 'nature':
        return Icons.water_drop_rounded;
      case 'viewpoint':
        return Icons.landscape_rounded;
      case 'heritage':
        return Icons.fort_rounded;
      default:
        return Icons.place_rounded;
    }
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'temple':
        return AppColors.saffronPrimary;
      case 'nature':
        return AppColors.peacockTeal;
      case 'viewpoint':
        return AppColors.marigoldSecondary;
      case 'heritage':
        return const Color(0xFF8B5CF6);
      default:
        return AppColors.peacockTeal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentLang = Localizations.localeOf(context).languageCode;
    final title = attraction.localizedName(currentLang);
    final description = attraction.localizedDescription(currentLang);
    final categoryColor = _categoryColor(attraction.category);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.stoneBorder, width: 0.8),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image with Category & Elder Badges
            Stack(
              children: [
                Container(
                  height: 180,
                  width: double.infinity,
                  color: AppColors.templeStoneSurface,
                  child:
                      attraction.heroImageUrl != null &&
                          attraction.heroImageUrl!.isNotEmpty
                      ? Image.network(
                          attraction.heroImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              _buildPlaceholder(),
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return _buildPlaceholder(isLoading: true);
                          },
                        )
                      : _buildPlaceholder(),
                ),

                // Top gradient scrim for readability
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withAlpha(120),
                          Colors.transparent,
                          Colors.black.withAlpha(100),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),

                // Category Tag (Top-left)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: categoryColor,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(60),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _categoryIcon(attraction.category),
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          attraction.category.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bookmark Wishlist button & Distance badge (Top-right)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (attraction.distanceKm != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(160),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.near_me_rounded,
                                color: Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${attraction.distanceKm} km',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      InkWell(
                        onTap: onBookmarkToggle,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(160),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isBookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: isBookmarked
                                ? AppColors.marigoldSecondary
                                : Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom title overlay
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 10,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black87,
                          blurRadius: 6,
                          offset: Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Card Body: Timings, Accessibility & Details
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (description != null && description.isNotEmpty)
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.subtleGrey,
                        height: 1.35,
                      ),
                    ),
                  const SizedBox(height: 10),

                  // Accessibility & Elder Feature Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      // Best season & crowd indicator
                      if (attraction.bestSeason != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withAlpha(20),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.green.withAlpha(50)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 12,
                                color: Colors.green,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                attraction.bestSeason!,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),

                      if (attraction.isLiveGoogleResult)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withAlpha(20),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.blue.withAlpha(50)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.travel_explore_rounded,
                                size: 12,
                                color: Colors.blue,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Google Verified Discovery',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Steps indicator
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: attraction.stepCount == 0
                              ? AppColors.satvikGreen.withAlpha(20)
                              : attraction.stepCount > 100
                              ? AppColors.marigoldSecondary.withAlpha(25)
                              : AppColors.peacockTeal.withAlpha(20),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.stairs_rounded,
                              size: 14,
                              color: attraction.stepCount == 0
                                  ? AppColors.satvikGreen
                                  : attraction.stepCount > 100
                                  ? AppColors.saffronPrimary
                                  : AppColors.peacockTeal,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              attraction.stepCount == 0
                                  ? 'Level walk (0 steps)'
                                  : '${attraction.stepCount} steps',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: attraction.stepCount == 0
                                    ? AppColors.satvikGreen
                                    : attraction.stepCount > 100
                                    ? AppColors.saffronPrimary
                                    : AppColors.peacockTeal,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Wheelchair accessibility
                      if (attraction.wheelchairAccessible)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.satvikGreen.withAlpha(20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.accessible_rounded,
                                size: 14,
                                color: AppColors.satvikGreen,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Wheelchair',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.satvikGreen,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Ropeway (Udankhatola)
                      if (attraction.ropewayAvailable)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.saffronPrimary.withAlpha(20),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.cable_rounded,
                                size: 14,
                                color: AppColors.saffronPrimary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Ropeway',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.saffronPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Doli / Palanquin
                      if (attraction.doliAvailable)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.marigoldSecondary.withAlpha(25),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.airline_seat_recline_extra_rounded,
                                size: 14,
                                color: AppColors.saffronPrimary,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Doli / Palanquin',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.saffronPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.stoneBorder),
                  const SizedBox(height: 8),

                  // Bottom row: Opening hours & details arrow
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_filled_rounded,
                            size: 15,
                            color: AppColors.peacockTeal,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            attraction.openingTime != null &&
                                    attraction.closingTime != null
                                ? '${attraction.openingTime!.substring(0, 5)} - ${attraction.closingTime!.substring(0, 5)}'
                                : 'All Day',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.darkSlate,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            l10n.viewDetails,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.saffronPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 12,
                            color: AppColors.saffronPrimary,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder({bool isLoading = false}) {
    return Container(
      color: AppColors.templeStoneSurface,
      alignment: Alignment.center,
      child: isLoading
          ? const CircularProgressIndicator(strokeWidth: 2)
          : const Icon(
              Icons.temple_hindu_rounded,
              size: 48,
              color: AppColors.subtleGrey,
            ),
    );
  }
}
