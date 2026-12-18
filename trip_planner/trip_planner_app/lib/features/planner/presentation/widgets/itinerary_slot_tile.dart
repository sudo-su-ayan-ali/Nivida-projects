// Itinerary Slot Timeline Tile
// YatraDS Design System Compliant with Category, Timings & Elder Accessibility tags

import 'package:flutter/material.dart';
import '../../domain/models/itinerary_plan.dart';
import '../../../../app/theme/app_colors.dart';

class ItinerarySlotTile extends StatelessWidget {
  final ItinerarySlot slot;
  final bool isLast;

  const ItinerarySlotTile({
    super.key,
    required this.slot,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, color, label) = _getActivityMeta(slot.activityType);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline indicator
          SizedBox(
            width: 48,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.stoneBorder,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Content Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.stoneBorder),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Time & Activity Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.templeStoneSurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time, size: 13, color: AppColors.subtleGrey),
                                const SizedBox(width: 4),
                                Text(
                                  '${slot.startTime} - ${slot.endTime}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Attraction Name
                      Text(
                        slot.attractionName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkSlate,
                        ),
                      ),

                      // Notes
                      if (slot.notes != null && slot.notes!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          slot.notes!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.subtleGrey,
                            height: 1.35,
                          ),
                        ),
                      ],

                      // Accessibility Note
                      if (slot.accessibilityNote != null && slot.accessibilityNote!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.accessible, size: 15, color: AppColors.satvikGreen),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  slot.accessibilityNote!,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: const Color(0xFF166534),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color, String) _getActivityMeta(ActivityType type) {
    switch (type) {
      case ActivityType.templeDarshan:
        return (Icons.temple_hindu, AppColors.saffronPrimary, 'Temple Darshan');
      case ActivityType.sightseeing:
        return (Icons.photo_camera, Colors.teal, 'Sightseeing');
      case ActivityType.mealBreak:
        return (Icons.restaurant, Colors.orange.shade800, 'Satvik Meal');
      case ActivityType.restBuffer:
        return (Icons.hotel, Colors.indigo, 'Rest Buffer');
      case ActivityType.transit:
        return (Icons.directions_car, Colors.blueGrey, 'Transit Route');
    }
  }
}
