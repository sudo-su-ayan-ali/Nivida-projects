import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

/// Main workspace sections available on the Master Admin Dashboard.
enum MasterAdminSection {
  dashboard,
  courses,
  coordinators,
  analytics,
  settings,
  help,
}

extension MasterAdminSectionMeta on MasterAdminSection {
  String get label => switch (this) {
        MasterAdminSection.dashboard => 'Dashboard',
        MasterAdminSection.courses => 'Courses',
        MasterAdminSection.coordinators => 'Coordinators',
        MasterAdminSection.analytics => 'Analytics',
        MasterAdminSection.settings => 'Settings',
        MasterAdminSection.help => 'Help',
      };

  String get mobileLabel => switch (this) {
        MasterAdminSection.dashboard => 'Home',
        MasterAdminSection.courses => 'Courses',
        MasterAdminSection.coordinators => 'Team',
        MasterAdminSection.analytics => 'Stats',
        MasterAdminSection.settings => 'Settings',
        MasterAdminSection.help => 'Help',
      };

  String get eyebrow => switch (this) {
        MasterAdminSection.dashboard => 'EXECUTIVE OVERVIEW',
        MasterAdminSection.courses => 'COURSE CATALOG',
        MasterAdminSection.coordinators => 'FACULTY & PAYROLL',
        MasterAdminSection.analytics => 'REVENUE INTELLIGENCE',
        MasterAdminSection.settings => 'INSTITUTE SETTINGS',
        MasterAdminSection.help => 'SUPPORT CENTER',
      };

  String get subtitle => switch (this) {
        MasterAdminSection.dashboard =>
          'Organization revenue, active students, course growth, and coordinator status',
        MasterAdminSection.courses =>
          'Add, edit, filter, and manage all courses across your organization',
        MasterAdminSection.coordinators =>
          'Manage coordinator logins, passwords, courses, payouts, and leaves',
        MasterAdminSection.analytics =>
          'Revenue sources, operating expenses, and net profit breakdown',
        MasterAdminSection.settings =>
          'Organization profile, subscription plan, and platform preferences',
        MasterAdminSection.help =>
          'Documentation, walkthrough guides, and frequently asked questions',
      };

  IconData get icon => switch (this) {
        MasterAdminSection.dashboard => Icons.space_dashboard_outlined,
        MasterAdminSection.courses => Icons.menu_book_outlined,
        MasterAdminSection.coordinators => Icons.people_alt_outlined,
        MasterAdminSection.analytics => Icons.analytics_outlined,
        MasterAdminSection.settings => Icons.settings_outlined,
        MasterAdminSection.help => Icons.help_outline_rounded,
      };

  IconData get activeIcon => switch (this) {
        MasterAdminSection.dashboard => Icons.space_dashboard_rounded,
        MasterAdminSection.courses => Icons.menu_book_rounded,
        MasterAdminSection.coordinators => Icons.people_alt_rounded,
        MasterAdminSection.analytics => Icons.analytics_rounded,
        MasterAdminSection.settings => Icons.settings_rounded,
        MasterAdminSection.help => Icons.help_rounded,
      };
}

/// Compact pill badge used across Master Admin cards and headers.
class MasterPillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;

  const MasterPillBadge({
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

/// Section header block with optional trailing badge or action.
class MasterSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const MasterSectionHeader({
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
                  fontSize: 17.5,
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

/// Shared filter chip strip matching the redesigned Bento workspace styling.
class MasterFilterChipStrip extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const MasterFilterChipStrip({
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

/// Declarative metric card definition for Master Admin Bento KPI grids.
typedef MasterKpiItem = ({
  String label,
  String value,
  String? delta,
  IconData icon,
  Color color,
  bool positive,
});

/// Responsive Bento KPI grid with overflow-safe Flexible delta pills.
class MasterKpiGrid extends StatelessWidget {
  final List<MasterKpiItem> items;
  final int desktopColumns;

  const MasterKpiGrid({
    super.key,
    required this.items,
    this.desktopColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, c) {
        final cols = c.maxWidth >= 720
            ? desktopColumns
            : (c.maxWidth >= 320 ? 2 : 1);
        const spacing = 12.0;
        final width = (c.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final item in items)
              SizedBox(width: width, child: _MasterBentoKpiCard(item: item)),
          ],
        );
      },
    );
  }
}

class _MasterBentoKpiCard extends StatelessWidget {
  final MasterKpiItem item;

  const _MasterBentoKpiCard({required this.item});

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

/// Editorial split Bento hero for the Master Admin overview tab.
class MasterHeroBanner extends StatelessWidget {
  final int coordinatorCount;
  final int activeCoordinators;
  final int courseCount;
  final int paidCount;
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenAnalytics;

  const MasterHeroBanner({
    super.key,
    required this.coordinatorCount,
    required this.activeCoordinators,
    required this.courseCount,
    required this.paidCount,
    required this.onOpenCourses,
    required this.onOpenAnalytics,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final wide = constraints.maxWidth >= 720;
        final primary = _MasterHeroPrimary(
          coordinatorCount: coordinatorCount,
          courseCount: courseCount,
          onOpenCourses: onOpenCourses,
          onOpenAnalytics: onOpenAnalytics,
        );
        final pulse = _MasterHeroPulse(
          coordinatorCount: coordinatorCount,
          activeCoordinators: activeCoordinators,
          paidCount: paidCount,
          courseCount: courseCount,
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

class _MasterHeroPrimary extends StatelessWidget {
  final int coordinatorCount;
  final int courseCount;
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenAnalytics;

  const _MasterHeroPrimary({
    required this.coordinatorCount,
    required this.courseCount,
    required this.onOpenCourses,
    required this.onOpenAnalytics,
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
            top: -32,
            child: Container(
              width: 155,
              height: 155,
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
                      color: AppTheme.emerald.withAlpha(36),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppTheme.emerald.withAlpha(110)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 13,
                          color: AppTheme.emerald,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'GREENFIELD INSTITUTE',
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
                      '$courseCount courses · $coordinatorCount coordinators',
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
                'Master Admin Command Center',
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
                'Monitor revenue momentum, oversee your course catalog, provision coordinator logins, and process payroll across your organization.',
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
                      'Browse Catalog',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onOpenAnalytics,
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
                    icon: const Icon(Icons.analytics_rounded, size: 17),
                    label: Text(
                      'View Financials',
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

class _MasterHeroPulse extends StatelessWidget {
  final int coordinatorCount;
  final int activeCoordinators;
  final int paidCount;
  final int courseCount;

  const _MasterHeroPulse({
    required this.coordinatorCount,
    required this.activeCoordinators,
    required this.paidCount,
    required this.courseCount,
  });

  @override
  Widget build(BuildContext context) {
    final pct = coordinatorCount == 0
        ? 0
        : ((activeCoordinators / coordinatorCount) * 100).round();
    final ringVal = (pct / 100).clamp(0.0, 1.0).toDouble();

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
                      value: ringVal,
                      strokeWidth: 7,
                      backgroundColor: AppTheme.lavender,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.emerald,
                      ),
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Text(
                        '$pct%',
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
                      'FACULTY HEALTH',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.periwinkleDark,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Org Snapshot',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$activeCoordinators/$coordinatorCount active',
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
                  child: _MiniExecMetric(
                    label: 'Catalog',
                    value: '$courseCount',
                    color: AppTheme.periwinkleDark,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                Expanded(
                  child: _MiniExecMetric(
                    label: 'Paid',
                    value: '$paidCount/$coordinatorCount',
                    color: AppTheme.emerald,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                const Expanded(
                  child: _MiniExecMetric(
                    label: 'Plan',
                    value: 'Ent.',
                    color: AppTheme.violetFg,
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

class _MiniExecMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniExecMetric({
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
