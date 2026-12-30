import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

/// Main workspace sections available on the Coordinator Dashboard.
enum CoordinatorSection {
  dashboard,
  courses,
  students,
  payout,
  liveWorkshop,
  help,
}

extension CoordinatorSectionMeta on CoordinatorSection {
  String get label => switch (this) {
        CoordinatorSection.dashboard => 'Dashboard',
        CoordinatorSection.courses => 'Courses',
        CoordinatorSection.students => 'Students',
        CoordinatorSection.payout => 'Payout',
        CoordinatorSection.liveWorkshop => 'Live Workshop',
        CoordinatorSection.help => 'Help & Chat',
      };

  String get mobileLabel => switch (this) {
        CoordinatorSection.dashboard => 'Home',
        CoordinatorSection.courses => 'Courses',
        CoordinatorSection.students => 'Students',
        CoordinatorSection.payout => 'Payout',
        CoordinatorSection.liveWorkshop => 'Live',
        CoordinatorSection.help => 'Help',
      };

  String get eyebrow => switch (this) {
        CoordinatorSection.dashboard => 'FACULTY STUDIO',
        CoordinatorSection.courses => 'COURSE STUDIO',
        CoordinatorSection.students => 'LEARNER INSIGHTS',
        CoordinatorSection.payout => 'COMPENSATION',
        CoordinatorSection.liveWorkshop => 'BROADCAST STUDIO',
        CoordinatorSection.help => 'SUPPORT DESK',
      };

  String get subtitle => switch (this) {
        CoordinatorSection.dashboard =>
          'Overview of your courses, study files, learners, and assessments',
        CoordinatorSection.courses =>
          'Select a course to upload content, publish 3D labs, and manage tests',
        CoordinatorSection.students =>
          'Monitor learner progress, test performance, and reminders',
        CoordinatorSection.payout =>
          'Monthly compensation summary and payout records',
        CoordinatorSection.liveWorkshop =>
          'Schedule, notify learners, and launch live interactive classes',
        CoordinatorSection.help =>
          'Direct support chat, guides, and frequently asked questions',
      };

  IconData get icon => switch (this) {
        CoordinatorSection.dashboard => Icons.space_dashboard_outlined,
        CoordinatorSection.courses => Icons.menu_book_outlined,
        CoordinatorSection.students => Icons.people_alt_outlined,
        CoordinatorSection.payout => Icons.payments_outlined,
        CoordinatorSection.liveWorkshop => Icons.videocam_outlined,
        CoordinatorSection.help => Icons.support_agent_outlined,
      };

  IconData get activeIcon => switch (this) {
        CoordinatorSection.dashboard => Icons.space_dashboard_rounded,
        CoordinatorSection.courses => Icons.menu_book_rounded,
        CoordinatorSection.students => Icons.people_alt_rounded,
        CoordinatorSection.payout => Icons.payments_rounded,
        CoordinatorSection.liveWorkshop => Icons.videocam_rounded,
        CoordinatorSection.help => Icons.support_agent_rounded,
      };
}

/// Shared filter chip strip matching the redesigned Bento workspace styling.
class CoordinatorFilterChipStrip extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const CoordinatorFilterChipStrip({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(
              option,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected == option ? Colors.white : AppTheme.inkSoft,
              ),
            ),
            selected: selected == option,
            showCheckmark: false,
            backgroundColor: Colors.white,
            selectedColor: AppTheme.navy,
            side: BorderSide(
              color: selected == option
                  ? AppTheme.navy
                  : AppTheme.ink.withAlpha(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            onSelected: (_) => onSelected(option),
          ),
      ],
    );
  }
}

/// Section header block with optional trailing widget (count pill or action).
class CoordinatorSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const CoordinatorSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.01,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 10),
          trailing!,
        ],
      ],
    );
  }
}

/// Compact pill badge used across coordinator cards.
class CoordinatorPillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;

  const CoordinatorPillBadge({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withAlpha(20),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial split Bento hero for the Coordinator overview tab.
class CoordinatorHeroBanner extends StatelessWidget {
  final int totalCourses;
  final int totalStudents;
  final int totalActive;
  final int totalTests;
  final int avgProgress;
  final int liveCount;
  final int serverDocsCount;
  final int driveLinksCount;
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenWorkshops;

  const CoordinatorHeroBanner({
    super.key,
    required this.totalCourses,
    required this.totalStudents,
    required this.totalActive,
    required this.totalTests,
    required this.avgProgress,
    required this.liveCount,
    required this.serverDocsCount,
    required this.driveLinksCount,
    required this.onOpenCourses,
    required this.onOpenWorkshops,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final wide = constraints.maxWidth >= 720;
        final primary = _CoordinatorHeroPrimary(
          totalCourses: totalCourses,
          totalActive: totalActive,
          totalTests: totalTests,
          liveCount: liveCount,
          onOpenCourses: onOpenCourses,
          onOpenWorkshops: onOpenWorkshops,
        );
        final pulse = _CoordinatorHeroPulse(
          avgProgress: avgProgress,
          totalActive: totalActive,
          totalStudents: totalStudents,
          serverDocsCount: serverDocsCount,
          driveLinksCount: driveLinksCount,
        );

        if (!wide) {
          return Column(
            children: [
              primary,
              const SizedBox(height: 12),
              pulse,
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 7, child: primary),
              const SizedBox(width: 14),
              Expanded(flex: 4, child: pulse),
            ],
          ),
        );
      },
    );
  }
}

class _CoordinatorHeroPrimary extends StatelessWidget {
  final int totalCourses;
  final int totalActive;
  final int totalTests;
  final int liveCount;
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenWorkshops;

  const _CoordinatorHeroPrimary({
    required this.totalCourses,
    required this.totalActive,
    required this.totalTests,
    required this.liveCount,
    required this.onOpenCourses,
    required this.onOpenWorkshops,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, Color(0xFF1E1B4B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.periwinkle.withAlpha(55)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.periwinkle.withAlpha(24),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: (liveCount > 0 ? AppTheme.rose : AppTheme.emerald)
                          .withAlpha(38),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: (liveCount > 0 ? AppTheme.rose : AppTheme.emerald)
                            .withAlpha(110),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          liveCount > 0
                              ? Icons.radio_button_checked_rounded
                              : Icons.verified_rounded,
                          size: 13,
                          color: liveCount > 0
                              ? AppTheme.rose
                              : AppTheme.emerald,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          liveCount > 0
                              ? '$liveCount SESSION LIVE NOW'
                              : 'FACULTY STUDIO READY',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$totalCourses courses · $totalTests test sets',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withAlpha(220),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Welcome back, Dr. Ananya',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.15,
                  letterSpacing: -0.02,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$totalActive active learners synced across your subjects. Upload notes, build 3D labs, or launch a live class in one click.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: Colors.white.withAlpha(185),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: onOpenCourses,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.periwinkle,
                      foregroundColor: AppTheme.navy,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.menu_book_rounded, size: 17),
                    label: Text(
                      'Manage Content',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onOpenWorkshops,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withAlpha(65)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.videocam_rounded, size: 17),
                    label: Text(
                      'Open Live Studio',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CoordinatorHeroPulse extends StatelessWidget {
  final int avgProgress;
  final int totalActive;
  final int totalStudents;
  final int serverDocsCount;
  final int driveLinksCount;

  const _CoordinatorHeroPulse({
    required this.avgProgress,
    required this.totalActive,
    required this.totalStudents,
    required this.serverDocsCount,
    required this.driveLinksCount,
  });

  @override
  Widget build(BuildContext context) {
    final activeRate =
        totalStudents == 0 ? 0 : ((totalActive / totalStudents) * 100).round();
    final ringValue = (avgProgress / 100).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.ink.withAlpha(10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              SizedBox(
                width: 68,
                height: 68,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: ringValue,
                      strokeWidth: 7,
                      backgroundColor: AppTheme.lavender,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.periwinkleDark,
                      ),
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Text(
                        '$avgProgress%',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COHORT AVG',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.periwinkleDark,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Course Mastery',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$activeRate% active rate',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.creamDark,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MiniPulseMetric(
                    label: 'Server Docs',
                    value: '$serverDocsCount',
                    color: AppTheme.periwinkleDark,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                Expanded(
                  child: _MiniPulseMetric(
                    label: 'Drive Links',
                    value: '$driveLinksCount',
                    color: AppTheme.emerald,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                const Expanded(
                  child: _MiniPulseMetric(
                    label: 'Payout',
                    value: 'Sep 15',
                    color: AppTheme.amberFg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPulseMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniPulseMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
      ],
    );
  }
}

/// Declarative metric card definition for Bento KPI grids.
typedef CoordinatorKpiItem = ({
  String label,
  String value,
  String? delta,
  IconData icon,
  Color color,
  bool positive,
});

/// Responsive Bento KPI grid (4-up desktop, 2x2 tablet/mobile).
class CoordinatorKpiGrid extends StatelessWidget {
  final List<CoordinatorKpiItem> items;
  final int desktopColumns;

  const CoordinatorKpiGrid({
    super.key,
    required this.items,
    this.desktopColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, c) {
        final cols = c.maxWidth >= 700
            ? desktopColumns
            : (c.maxWidth >= 320 ? 2 : 1);
        const spacing = 12.0;
        final width = (c.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _CoordinatorBentoKpiCard(item: item),
              ),
          ],
        );
      },
    );
  }
}

class _CoordinatorBentoKpiCard extends StatelessWidget {
  final CoordinatorKpiItem item;

  const _CoordinatorBentoKpiCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final deltaColor = item.positive ? AppTheme.emerald : AppTheme.rose;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: item.color.withAlpha(20),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(item.icon, size: 19, color: item.color),
              ),
              if (item.delta != null) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: deltaColor.withAlpha(18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.delta!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: deltaColor,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.ink,
              height: 1.05,
              letterSpacing: -0.02,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 3,
            width: 34,
            decoration: BoxDecoration(
              color: item.color.withAlpha(90),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

/// Redesigned course card for both the Dashboard overview and Courses tab.
class CoordinatorCourseCard extends StatelessWidget {
  final AssignedCourse course;
  final VoidCallback onTap;
  final bool expanded;

  const CoordinatorCourseCard({
    super.key,
    required this.course,
    required this.onTap,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.categoryColors(course.category);
    final bg = palette.$1;
    final fg = palette.$2;
    final videoPct = course.totalVideos == 0
        ? 0
        : ((course.videoCount / course.totalVideos) * 100).round().clamp(0, 100);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: AppTheme.ink.withAlpha(10)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(expanded ? 20 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: expanded ? 58 : 52,
                    height: expanded ? 58 : 52,
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      course.emoji,
                      style: TextStyle(fontSize: expanded ? 28 : 25),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            CoordinatorPillBadge(
                              label: course.category,
                              color: fg,
                              backgroundColor: bg,
                            ),
                            CoordinatorPillBadge(
                              label: '${course.avgProgress}% avg',
                              color: AppTheme.periwinkleDark,
                              backgroundColor: AppTheme.lavender,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          course.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: expanded ? 17 : 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppTheme.creamDark,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ProgressMeter(
                      value: videoPct,
                      height: 6,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${course.videoCount}/${course.totalVideos} videos',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.inkSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _CourseMetaChip(
                    icon: Icons.people_outline_rounded,
                    text: '${course.activeStudents}/${course.studentsCount} active',
                  ),
                  _CourseMetaChip(
                    icon: Icons.folder_outlined,
                    text: '${course.materials.length} materials',
                  ),
                  _CourseMetaChip(
                    icon: Icons.quiz_outlined,
                    text: '${course.testSeriesCount} tests',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CourseMetaChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _CourseMetaChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: AppTheme.muted),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.inkSoft,
          ),
        ),
      ],
    );
  }
}

/// Redesigned course material row preserving View / Download / Storage badges.
class CoordinatorMaterialRow extends StatelessWidget {
  final CourseMaterial material;
  final String courseName;
  final VoidCallback? onView;
  final VoidCallback? onDownload;

  const CoordinatorMaterialRow({
    super.key,
    required this.material,
    required this.courseName,
    this.onView,
    this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = switch (material.type) {
      'pdf' => (Icons.picture_as_pdf_outlined, AppTheme.rose),
      'video' => (Icons.play_circle_outline_rounded, AppTheme.periwinkleDark),
      'photo' || 'image' => (Icons.image_outlined, AppTheme.violet),
      'assignment' => (Icons.assignment_outlined, AppTheme.amberFg),
      'test' => (Icons.quiz_outlined, AppTheme.coral),
      _ => (Icons.note_outlined, AppTheme.emerald),
    };

    final hasDrive =
        material.externalUrl != null && material.externalUrl!.trim().isNotEmpty;
    final hasServer =
        material.storagePath != null && material.storagePath!.trim().isNotEmpty;
    final badgeLabel =
        hasDrive ? 'Google Drive' : (hasServer ? 'Server' : 'Not uploaded');
    final badgeColor = hasDrive
        ? AppTheme.emerald
        : (hasServer ? AppTheme.periwinkleDark : AppTheme.amberFg);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: (hasDrive || hasServer) ? onView : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withAlpha(18),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            material.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        CoordinatorPillBadge(
                          label: badgeLabel,
                          color: badgeColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$courseName · ${material.size} · ${material.downloads} downloads',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasDrive || hasServer) ...[
                IconButton(
                  tooltip: 'View',
                  onPressed: onView,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  color: AppTheme.inkSoft,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Download',
                  onPressed: onDownload,
                  icon: Icon(
                    hasDrive
                        ? Icons.open_in_new_rounded
                        : Icons.download_outlined,
                    size: 18,
                  ),
                  color: hasDrive ? AppTheme.emerald : AppTheme.periwinkleDark,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Redesigned test series row with status accent bar and badge.
class CoordinatorTestSeriesCard extends StatelessWidget {
  final TestSeriesInfo test;
  final String courseName;

  const CoordinatorTestSeriesCard({
    super.key,
    required this.test,
    required this.courseName,
  });

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon) = switch (test.status) {
      'live' => (AppTheme.rose, Icons.radio_button_checked_rounded),
      'scheduled' => (AppTheme.amberFg, Icons.schedule_rounded),
      'completed' => (AppTheme.emerald, Icons.check_circle_rounded),
      _ => (AppTheme.muted, Icons.edit_note_rounded),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(16),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: color.withAlpha(18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Icon(icon, size: 17, color: color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            test.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$courseName · ${test.questions} Q · ${test.duration}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    CoordinatorPillBadge(label: test.status, color: color),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Redesigned learner progress card for the Students tab.
class CoordinatorStudentCard extends StatelessWidget {
  final StudentProgress student;
  final String courseName;
  final bool isLiveSynced;
  final VoidCallback onTap;

  const CoordinatorStudentCard({
    super.key,
    required this.student,
    required this.courseName,
    required this.onTap,
    this.isLiveSynced = false,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (student.status) {
      'Active' => AppTheme.emerald,
      'At Risk' => AppTheme.rose,
      _ => AppTheme.muted,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppTheme.ink.withAlpha(9)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Stack(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.periwinkle, AppTheme.lavender],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        student.avatar,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    if (isLiveSynced)
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppTheme.emerald,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            student.name,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.ink,
                            ),
                          ),
                          CoordinatorPillBadge(
                            label: student.status,
                            color: statusColor,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$courseName · ${student.testsCompleted} tests · ${student.avgScore}% avg · ${student.lastActive}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppTheme.muted,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        children: [
                          Expanded(
                            child: ProgressMeter(
                              value: student.progress,
                              height: 6,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${student.progress}%',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: student.progress >= 70
                                  ? AppTheme.emerald
                                  : AppTheme.coral,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppTheme.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Midnight-navy salary hero banner for the Payout tab.
class CoordinatorPayoutHero extends StatelessWidget {
  final int currentSalary;
  final String nextPayoutDate;

  const CoordinatorPayoutHero({
    super.key,
    required this.currentSalary,
    required this.nextPayoutDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, Color(0xFF1E1B4B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.periwinkle.withAlpha(50)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            bottom: -36,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.periwinkle.withAlpha(22),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CURRENT MONTH SALARY',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white.withAlpha(165),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatINR(currentSalary),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 36,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.03,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.amber.withAlpha(35),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppTheme.amber.withAlpha(100),
                            ),
                          ),
                          child: Text(
                            'Processing',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.amber,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withAlpha(18),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Next release: $nextPayoutDate',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withAlpha(220),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.periwinkle.withAlpha(32),
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  color: AppTheme.periwinkle,
                  size: 30,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Payout history row that adapts cleanly across desktop table and mobile card widths.
class CoordinatorPayoutRow extends StatelessWidget {
  final PayoutRecord record;
  final bool compact;

  const CoordinatorPayoutRow({
    super.key,
    required this.record,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (record.status) {
      'Paid' => AppTheme.emerald,
      'Processing' => AppTheme.amberFg,
      'Pending' => AppTheme.rose,
      _ => AppTheme.muted,
    };

    if (compact) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppTheme.ink.withAlpha(6)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: statusColor.withAlpha(18),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.receipt_long_rounded,
                size: 18,
                color: statusColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.month,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  Text(
                    record.paidOn,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatINR(record.amount),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 3),
                CoordinatorPillBadge(
                  label: record.status,
                  color: statusColor,
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: AppTheme.ink.withAlpha(6)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.creamDark,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.calendar_today_rounded,
                    size: 14,
                    color: AppTheme.inkSoft,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    record.month,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              formatINR(record.amount),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              record.paidOn,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                color: AppTheme.muted,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerLeft,
              child: CoordinatorPillBadge(
                label: record.status,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Redesigned live workshop agenda card preserving all status workflows.
class CoordinatorWorkshopCard extends StatelessWidget {
  final LiveWorkshop workshop;
  final VoidCallback onStartLive;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onNotify;
  final VoidCallback onViewRecording;
  final VoidCallback onPublish;

  const CoordinatorWorkshopCard({
    super.key,
    required this.workshop,
    required this.onStartLive,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
    required this.onNotify,
    required this.onViewRecording,
    required this.onPublish,
  });

  @override
  Widget build(BuildContext context) {
    final (Color statusColor, IconData statusIcon, String statusLabel) =
        switch (workshop.status) {
      'live' => (
          AppTheme.rose,
          Icons.radio_button_checked_rounded,
          'LIVE NOW',
        ),
      'upcoming' => (AppTheme.amberFg, Icons.schedule_rounded, 'UPCOMING'),
      'completed' => (
          AppTheme.emerald,
          Icons.check_circle_rounded,
          'COMPLETED',
        ),
      _ => (AppTheme.muted, Icons.edit_note_rounded, 'DRAFT'),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: workshop.status == 'live'
              ? AppTheme.rose.withAlpha(75)
              : AppTheme.ink.withAlpha(9),
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(20),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CoordinatorPillBadge(
                          label: statusLabel,
                          color: statusColor,
                          icon: statusIcon,
                        ),
                        const Spacer(),
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') {
                              onEdit();
                            } else if (v == 'duplicate') {
                              onDuplicate();
                            } else if (v == 'delete') {
                              onDelete();
                            }
                          },
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            color: AppTheme.muted,
                            size: 18,
                          ),
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                            const PopupMenuItem(
                              value: 'duplicate',
                              child: Text('Duplicate'),
                            ),
                            if (workshop.status != 'completed')
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      workshop.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        _WorkshopMetaTag(
                          icon: Icons.event_outlined,
                          label: workshop.scheduledOn,
                        ),
                        _WorkshopMetaTag(
                          icon: Icons.timer_outlined,
                          label: workshop.duration,
                        ),
                        _WorkshopMetaTag(
                          icon: Icons.people_outline_rounded,
                          label: '${workshop.registered} registered',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (workshop.status == 'live')
                      ElevatedButton.icon(
                        onPressed: onStartLive,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.rose,
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.videocam_rounded, size: 16),
                        label: const Text('Start Live Now'),
                      )
                    else if (workshop.status == 'upcoming')
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: onStartLive,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.rose,
                              foregroundColor: Colors.white,
                              elevation: 0,
                            ),
                            icon: const Icon(Icons.videocam_rounded, size: 16),
                            label: const Text('Start Live Now'),
                          ),
                          OutlinedButton.icon(
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: const Text('Edit'),
                          ),
                          ElevatedButton.icon(
                            onPressed: onNotify,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.navy,
                              foregroundColor: Colors.white,
                              elevation: 0,
                            ),
                            icon: const Icon(
                              Icons.notifications_active_outlined,
                              size: 16,
                            ),
                            label: const Text('Notify Students'),
                          ),
                        ],
                      )
                    else if (workshop.status == 'completed')
                      OutlinedButton.icon(
                        onPressed: onViewRecording,
                        icon: const Icon(
                          Icons.play_circle_outline_rounded,
                          size: 16,
                        ),
                        label: const Text('View Recording'),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: onPublish,
                        icon: const Icon(Icons.send_rounded, size: 16),
                        label: const Text('Publish'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkshopMetaTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _WorkshopMetaTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.creamDark,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: AppTheme.inkSoft),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive support quick-card for the Help & Chat tab.
class CoordinatorHelpCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const CoordinatorHelpCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: AppTheme.ink.withAlpha(9)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withAlpha(18),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 21, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: AppTheme.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Styled chat bubble used inside the Coordinator support chat panel.
class CoordinatorChatBubble extends StatelessWidget {
  final bool isSupport;
  final String text;

  const CoordinatorChatBubble({
    super.key,
    required this.isSupport,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            isSupport ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isSupport) ...[
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppTheme.lavender,
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.support_agent_rounded,
                size: 15,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: isSupport ? AppTheme.creamDark : AppTheme.navy,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isSupport ? 4 : 16),
                  bottomRight: Radius.circular(isSupport ? 16 : 4),
                ),
              ),
              child: Text(
                text,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: isSupport ? AppTheme.inkSoft : Colors.white,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
