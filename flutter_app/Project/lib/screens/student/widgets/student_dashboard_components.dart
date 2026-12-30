import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

/// Main workspace sections available on the Student Dashboard.
enum StudentSection {
  overview,
  courses,
  lab3d,
  resources,
  sessions,
}

extension StudentSectionMeta on StudentSection {
  String get label => switch (this) {
        StudentSection.overview => 'Overview',
        StudentSection.courses => 'My Courses',
        StudentSection.lab3d => '3D Lab',
        StudentSection.resources => 'Resources',
        StudentSection.sessions => 'Live & Tests',
      };

  String get mobileLabel => switch (this) {
        StudentSection.overview => 'Home',
        StudentSection.courses => 'Courses',
        StudentSection.lab3d => '3D Lab',
        StudentSection.resources => 'Docs',
        StudentSection.sessions => 'Live',
      };

  String get subtitle => switch (this) {
        StudentSection.overview =>
          'Your courses, 3D labs, study files, and live schedule at a glance',
        StudentSection.courses =>
          'Track enrolled courses and discover new subjects',
        StudentSection.lab3d =>
          'Interactive step-by-step 3D diagrams published for your courses',
        StudentSection.resources =>
          'Server-hosted notes, question papers, and Google Drive media',
        StudentSection.sessions =>
          'Live workshops, mock tests, and session reminders',
      };

  IconData get icon => switch (this) {
        StudentSection.overview => Icons.space_dashboard_outlined,
        StudentSection.courses => Icons.menu_book_outlined,
        StudentSection.lab3d => Icons.view_in_ar_outlined,
        StudentSection.resources => Icons.folder_copy_outlined,
        StudentSection.sessions => Icons.event_available_outlined,
      };

  IconData get activeIcon => switch (this) {
        StudentSection.overview => Icons.space_dashboard_rounded,
        StudentSection.courses => Icons.menu_book_rounded,
        StudentSection.lab3d => Icons.view_in_ar_rounded,
        StudentSection.resources => Icons.folder_copy_rounded,
        StudentSection.sessions => Icons.event_available_rounded,
      };
}

/// Reusable horizontal filter-chip strip shared across student dashboard tabs.
class StudentFilterChipStrip extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const StudentFilterChipStrip({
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

/// Redesigned split Bento hero combining active learning CTA + mastery ring.
class StudentHeroBanner extends StatelessWidget {
  final Course? continueCourse;
  final int continueProgress;
  final int enrolledCount;
  final int model3dCount;
  final VoidCallback onResume;
  final VoidCallback onBrowseCatalog;
  final VoidCallback onOpen3dLab;

  const StudentHeroBanner({
    super.key,
    required this.continueCourse,
    required this.continueProgress,
    required this.enrolledCount,
    required this.model3dCount,
    required this.onResume,
    required this.onBrowseCatalog,
    required this.onOpen3dLab,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final wide = constraints.maxWidth >= 700;
        final mainCard = _HeroPrimaryPanel(
          continueCourse: continueCourse,
          continueProgress: continueProgress,
          onResume: onResume,
          onBrowseCatalog: onBrowseCatalog,
        );
        final focusCard = _HeroFocusPanel(
          continueCourse: continueCourse,
          continueProgress: continueProgress,
          enrolledCount: enrolledCount,
          model3dCount: model3dCount,
          onOpen3dLab: onOpen3dLab,
        );

        if (!wide) {
          return Column(
            children: [
              mainCard,
              const SizedBox(height: 12),
              focusCard,
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 7, child: mainCard),
              const SizedBox(width: 14),
              Expanded(flex: 4, child: focusCard),
            ],
          ),
        );
      },
    );
  }
}

class _HeroPrimaryPanel extends StatelessWidget {
  final Course? continueCourse;
  final int continueProgress;
  final VoidCallback onResume;
  final VoidCallback onBrowseCatalog;

  const _HeroPrimaryPanel({
    required this.continueCourse,
    required this.continueProgress,
    required this.onResume,
    required this.onBrowseCatalog,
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
            right: -28,
            top: -28,
            child: Container(
              width: 140,
              height: 140,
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
                      color: AppTheme.amber.withAlpha(35),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppTheme.amber.withAlpha(90)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 13,
                          color: AppTheme.amber,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'STREAK: 14 DAYS',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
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
                      color: AppTheme.emerald.withAlpha(30),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Live Sync On',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.mintBg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                continueCourse != null
                    ? 'Ready to continue?'
                    : 'Start learning today',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -0.02,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                continueCourse != null
                    ? 'You\'re $continueProgress% through "${continueCourse!.title}"'
                    : 'Browse the catalog and enroll in your first course',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  color: Colors.white.withAlpha(205),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: onResume,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.periwinkle,
                      foregroundColor: AppTheme.navy,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(
                      'Resume Learning',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onBrowseCatalog,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withAlpha(65)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    icon: const Icon(Icons.explore_outlined, size: 17),
                    label: const Text('All Courses'),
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

class _HeroFocusPanel extends StatelessWidget {
  final Course? continueCourse;
  final int continueProgress;
  final int enrolledCount;
  final int model3dCount;
  final VoidCallback onOpen3dLab;

  const _HeroFocusPanel({
    required this.continueCourse,
    required this.continueProgress,
    required this.enrolledCount,
    required this.model3dCount,
    required this.onOpen3dLab,
  });

  @override
  Widget build(BuildContext context) {
    final pct = continueProgress.clamp(0, 100);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.ink.withAlpha(12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COURSE MASTERY',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.periwinkleDark,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      continueCourse?.title ?? 'No Active Course',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 62,
                height: 62,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: pct / 100.0,
                      strokeWidth: 7,
                      backgroundColor: AppTheme.creamDark,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.periwinkleDark,
                      ),
                    ),
                    Center(
                      child: Text(
                        '$pct%',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.view_in_ar_rounded,
                  size: 18,
                  color: AppTheme.violetFg,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    model3dCount > 0
                        ? '$model3dCount 3D lab model${model3dCount == 1 ? '' : 's'} ready'
                        : '$enrolledCount active course${enrolledCount == 1 ? '' : 's'} synced',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onOpen3dLab,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Open →',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.periwinkleDark,
                    ),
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

/// Spotlight card when any workshop is actively streaming.
class StudentLiveSpotlightBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool isPaid;
  final VoidCallback onAction;

  const StudentLiveSpotlightBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isPaid,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.navy, Color(0xFF2B1228)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.rose.withAlpha(150)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppTheme.rose,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'LIVE NOW',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: onAction,
            style: ElevatedButton.styleFrom(
              backgroundColor: isPaid ? AppTheme.emerald : AppTheme.coral,
              foregroundColor: Colors.white,
            ),
            child: Text(isPaid ? 'Join Live' : 'Pay & Join'),
          ),
        ],
      ),
    );
  }
}

/// Four-tile responsive KPI strip rendered from declarative metric descriptors.
class StudentKpiGrid extends StatelessWidget {
  final int activeCoursesCount;
  final int resourcesCount;
  final int models3dCount;
  final int avgProgress;

  const StudentKpiGrid({
    super.key,
    required this.activeCoursesCount,
    required this.resourcesCount,
    required this.models3dCount,
    required this.avgProgress,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (
        value: '$activeCoursesCount',
        label: 'Active Courses',
        note: '$avgProgress% avg progress',
        icon: Icons.menu_book_rounded,
        bg: AppTheme.skyBg,
        fg: AppTheme.skyFg,
      ),
      (
        value: '42h',
        label: 'Learning Time',
        note: '14-day streak',
        icon: Icons.schedule_rounded,
        bg: AppTheme.mintBg,
        fg: AppTheme.mintFg,
      ),
      (
        value: '87',
        label: 'Avg Test Score',
        note: '$resourcesCount study files',
        icon: Icons.emoji_events_rounded,
        bg: AppTheme.amberBg,
        fg: AppTheme.amberFg,
      ),
      (
        value: '$models3dCount',
        label: '3D Lab Models',
        note: models3dCount > 0 ? 'Interactive' : 'Ready for topic',
        icon: Icons.view_in_ar_rounded,
        bg: AppTheme.violetBg,
        fg: AppTheme.violetFg,
      ),
    ];

    return LayoutBuilder(
      builder: (ctx, constraints) {
        final cols = constraints.maxWidth >= 700 ? 4 : 2;
        const spacing = 12.0;
        final width = (constraints.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final m in metrics)
              SizedBox(
                width: width,
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.ink.withAlpha(10)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: m.bg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Icon(m.icon, size: 18, color: m.fg),
                          ),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              m.note,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        m.value,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                          height: 1,
                          letterSpacing: -0.02,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m.label,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Redesigned enrolled course tile preserving 3D lab badges & progress readout.
class StudentEnrolledCourseCard extends StatelessWidget {
  final Course course;
  final int progress;
  final String lastAccessed;
  final int model3dCount;
  final VoidCallback onOpenPlayer;
  final VoidCallback? onOpen3d;

  const StudentEnrolledCourseCard({
    super.key,
    required this.course,
    required this.progress,
    required this.lastAccessed,
    this.model3dCount = 0,
    required this.onOpenPlayer,
    this.onOpen3d,
  });

  @override
  Widget build(BuildContext context) {
    final (catBg, catFg) = AppTheme.categoryColors(course.category);
    return InkWell(
      onTap: onOpenPlayer,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.ink.withAlpha(10)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(course.gradient[0]), Color(course.gradient[1])],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: Text(course.emoji, style: const TextStyle(fontSize: 27)),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: catBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          course.category,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: catFg,
                          ),
                        ),
                      ),
                      Text(
                        '$lastAccessed · ${course.lessons} lessons',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    course.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  if (model3dCount > 0) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: onOpen3d ?? onOpenPlayer,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.violetBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.view_in_ar_rounded,
                              size: 12,
                              color: AppTheme.violetFg,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$model3dCount 3D Interactive ${model3dCount == 1 ? 'Model' : 'Models'}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.violetFg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: ProgressMeter(value: progress, height: 7)),
                      const SizedBox(width: 10),
                      Text(
                        '$progress%',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.coral,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.cream,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: AppTheme.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive 3D diagram card used both in Overview carousel and 3D Lab tab.
class Student3dModelCard extends StatelessWidget {
  final Ai3dModel model;
  final VoidCallback onInteract;
  final bool expandedSummary;
  final double? width;

  const Student3dModelCard({
    super.key,
    required this.model,
    required this.onInteract,
    this.expandedSummary = false,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onInteract,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.navy, Color(0xFF172554)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.periwinkle.withAlpha(105)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.periwinkle.withAlpha(32),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.view_in_ar_rounded,
                          size: 13,
                          color: AppTheme.periwinkle,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '3D INTERACTIVE',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.periwinkle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${model.steps.length} steps',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              model.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                height: 1.25,
              ),
            ),
            if (expandedSummary) ...[
              const SizedBox(height: 6),
              Text(
                model.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: Colors.white70,
                  height: 1.4,
                ),
              ),
            ] else
              const Spacer(),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    model.formula,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.lavender,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Interact →',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.emerald,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Redesigned recommended course card linking directly to Checkout.
class StudentRecommendedCourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback onOpenCheckout;
  final double? width;

  const StudentRecommendedCourseCard({
    super.key,
    required this.course,
    required this.onOpenCheckout,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final (catBg, catFg) = AppTheme.categoryColors(course.category);
    return InkWell(
      onTap: onOpenCheckout,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.ink.withAlpha(10)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 88,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                gradient: LinearGradient(
                  colors: [Color(course.gradient[0]), Color(course.gradient[1])],
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(220),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        course.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: catFg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Center(
                    child: Text(
                      course.emoji,
                      style: const TextStyle(fontSize: 32),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    course.instructor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppTheme.amber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        course.rating.toString(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.inkSoft,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: catBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          formatINR(course.price),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                          ),
                        ),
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
}

/// Redesigned study resource card supporting Server & Google Drive View/Download.
class StudentResourceCard extends StatelessWidget {
  final Resource resource;
  final CourseMaterial? material;

  const StudentResourceCard({
    super.key,
    required this.resource,
    this.material,
  });

  (IconData, Color) get _visuals {
    switch (resource.type) {
      case 'pdf':
        return (Icons.picture_as_pdf_outlined, AppTheme.rose);
      case 'recording':
      case 'video':
        return (Icons.play_circle_outline, AppTheme.coral);
      case 'photo':
      case 'image':
        return (Icons.image_outlined, AppTheme.violet);
      case 'test':
        return (Icons.quiz_outlined, AppTheme.periwinkleDark);
      case 'assignment':
        return (Icons.assignment_outlined, AppTheme.amber);
      default:
        return (Icons.description_outlined, AppTheme.emerald);
    }
  }

  Future<void> _handleOpen(BuildContext context, {required bool download}) async {
    final mat = material ??
        CourseMaterial(
          id: resource.id,
          title: resource.title,
          type: resource.type,
          size: resource.size,
          uploadedOn: resource.uploadedOn,
          downloads: 0,
          externalUrl: resource.externalUrl,
          storagePath: resource.storagePath,
        );
    final ok = await PersistenceRepository().openOrDownloadMaterial(
      mat,
      download: download,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? (download
                    ? 'Downloading "${resource.title}"...'
                    : 'Opening "${resource.title}"...')
                : 'Downloaded "${resource.title}"',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openDetailsDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        title: Text(
          resource.title,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Source: ${resource.module}\nType: ${resource.type.toUpperCase()}\nSize: ${resource.size}\nUploaded: ${resource.uploadedOn}',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _handleOpen(context, download: false);
            },
            icon: const Icon(Icons.visibility_outlined, size: 16),
            label: const Text('View'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(ctx).pop();
              _handleOpen(context, download: true);
            },
            icon: const Icon(Icons.download_rounded, size: 16),
            label: const Text('Download'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _visuals;
    final hasDrive =
        resource.externalUrl != null && resource.externalUrl!.trim().isNotEmpty;
    final hasServer =
        resource.storagePath != null && resource.storagePath!.trim().isNotEmpty;
    final sourceLabel =
        hasDrive ? 'Google Drive' : (hasServer ? 'Server' : 'Included');
    final sourceColor =
        hasDrive ? AppTheme.emerald : (hasServer ? AppTheme.periwinkleDark : AppTheme.muted);

    return InkWell(
      onTap: () => _openDetailsDialog(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.ink.withAlpha(10)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withAlpha(18),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 20, color: color),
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
                          resource.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: sourceColor.withAlpha(22),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          sourceLabel,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: sourceColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${resource.module} · ${resource.size} · ${resource.uploadedOn}',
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
            IconButton(
              tooltip: 'View',
              onPressed: () => _handleOpen(context, download: false),
              icon: const Icon(Icons.visibility_outlined, size: 18),
              color: AppTheme.inkSoft,
              visualDensity: VisualDensity.compact,
            ),
            IconButton(
              tooltip: 'Download',
              onPressed: () => _handleOpen(context, download: true),
              icon: Icon(
                hasDrive ? Icons.open_in_new_rounded : Icons.download_rounded,
                size: 19,
              ),
              color: sourceColor,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}

/// Redesigned live workshop & upcoming test agenda card.
class StudentSessionCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool isLive;
  final bool isTest;
  final bool isPaid;
  final VoidCallback onJoinLive;
  final VoidCallback onPayToJoin;

  const StudentSessionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.isLive,
    required this.isTest,
    required this.isPaid,
    required this.onJoinLive,
    required this.onPayToJoin,
  });

  @override
  State<StudentSessionCard> createState() => _StudentSessionCardState();
}

class _StudentSessionCardState extends State<StudentSessionCard> {
  bool _reminderSet = false;

  @override
  Widget build(BuildContext context) {
    final isLive = widget.isLive;
    final isTest = widget.isTest;
    final accent = isLive
        ? AppTheme.rose
        : (isTest ? AppTheme.amberFg : AppTheme.periwinkleDark);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLive
              ? AppTheme.rose.withAlpha(65)
              : AppTheme.ink.withAlpha(10),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 46,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withAlpha(18),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              isLive
                  ? Icons.videocam_rounded
                  : (isTest
                      ? Icons.assignment_turned_in_rounded
                      : Icons.event_rounded),
              size: 20,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.rose,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'LIVE NOW',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Text(
                    isTest ? 'Test Tomorrow' : 'Workshop Soon',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                const SizedBox(height: 3),
                Text(
                  widget.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                Text(
                  widget.subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: () {
              if (isLive) {
                if (widget.isPaid) {
                  widget.onJoinLive();
                } else {
                  widget.onPayToJoin();
                }
                return;
              }
              setState(() => _reminderSet = !_reminderSet);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _reminderSet
                        ? (isTest ? 'Test reminder set!' : 'Workshop reminder set!')
                        : 'Reminder removed.',
                  ),
                  backgroundColor: AppTheme.coral,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _reminderSet
                  ? AppTheme.emerald
                  : (isLive && !widget.isPaid ? AppTheme.navy : accent),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              isLive
                  ? (widget.isPaid ? 'Join' : 'Pay & Join')
                  : (_reminderSet ? 'Set ✓' : 'Remind'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
