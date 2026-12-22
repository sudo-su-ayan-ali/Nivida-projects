import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/course_filter.dart';
import '../../../theme/app_theme.dart';
import 'course_card.dart';

class LandingCourseCatalog extends StatelessWidget {
  final NavigationStore app;
  final CourseFilter filter;
  final CourseSessionStore app2;
  final List<Course> courses;
  final bool isDesktop;

  const LandingCourseCatalog({
    super.key,
    required this.app,
    required this.app2,
    required this.filter,
    required this.courses,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context) {
    final crossCount = isDesktop ? 4 : 2;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth =
        (screenWidth - 40 - 12 * (crossCount - 1)) / crossCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Popular Courses',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.02,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Filter by format and find the perfect fit',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _FilterChip(
                label: 'All',
                active: filter.type == null,
                onTap: () => filter.setType(null),
              ),
              _FilterChip(
                label: '✨ Animation',
                active: filter.type == CourseType.animation,
                onTap: () => filter.setType(CourseType.animation),
              ),
              _FilterChip(
                label: '📚 Standard',
                active: filter.type == CourseType.standard,
                onTap: () => filter.setType(CourseType.standard),
              ),
              _FilterChip(
                label: '🔴 Live',
                active: filter.type == CourseType.live,
                onTap: () => filter.setType(CourseType.live),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: courses.map((course) {
              return SizedBox(
                width: cardWidth,
                child: CourseCard(course: course, app: app,app2: app2,),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppTheme.navy : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? AppTheme.navy : AppTheme.ink.withAlpha(12),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : AppTheme.inkSoft,
          ),
        ),
      ),
    );
  }
}