import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'master_course_card.dart';

class MasterCoursesSection extends StatelessWidget {
  final CourseType? selectedFilter;
  final ValueChanged<CourseType?> onFilterChanged;

  const MasterCoursesSection({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final filteredCourses = selectedFilter == null
        ? courses
        : courses.where((c) => c.type == selectedFilter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'All Courses',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.02,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('New course creation wizard opened.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Course'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${filteredCourses.length} courses across ${coordinators.length} coordinators',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _TypeFilterChip(
              label: 'All',
              active: selectedFilter == null,
              onTap: () => onFilterChanged(null),
            ),
            _TypeFilterChip(
              label: 'Animation',
              active: selectedFilter == CourseType.animation,
              onTap: () => onFilterChanged(CourseType.animation),
            ),
            _TypeFilterChip(
              label: 'Standard',
              active: selectedFilter == CourseType.standard,
              onTap: () => onFilterChanged(CourseType.standard),
            ),
            _TypeFilterChip(
              label: 'Live',
              active: selectedFilter == CourseType.live,
              onTap: () => onFilterChanged(CourseType.live),
            ),
          ],
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final columns = width >= 980
                ? 3
                : width >= 650
                    ? 2
                    : 1;
            const gap = 14.0;
            final cardWidth =
                columns == 1 ? width : (width - gap * (columns - 1)) / columns;

            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: filteredCourses
                  .map(
                    (course) => SizedBox(
                      width: cardWidth,
                      child: MasterCourseCard(course: course),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TypeFilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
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
      ),
    );
  }
}