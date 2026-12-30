import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';

/// Main workspace sections available on the Org Admin Dashboard.
enum AdminSection { overview, staff, courses, operations }

extension AdminSectionMeta on AdminSection {
  String get label => switch (this) {
        AdminSection.overview => 'Overview',
        AdminSection.staff => 'Coordinators & Staff',
        AdminSection.courses => 'Courses & Batches',
        AdminSection.operations => 'Operations',
      };

  String get mobileLabel => switch (this) {
        AdminSection.overview => 'Overview',
        AdminSection.staff => 'Staff',
        AdminSection.courses => 'Courses',
        AdminSection.operations => 'Ops',
      };

  String get eyebrow => switch (this) {
        AdminSection.overview => 'ADMIN OPERATIONS',
        AdminSection.staff => 'STAFF DIRECTORY',
        AdminSection.courses => 'BATCH CONTROL',
        AdminSection.operations => 'APPROVAL QUEUE',
      };

  String get subtitle => switch (this) {
        AdminSection.overview =>
          'Day-to-day organization operations, staff status, and batch health',
        AdminSection.staff =>
          'Monitor coordinator availability, leave balance, and assignments',
        AdminSection.courses =>
          'Open or pause batch enrollment across organization courses',
        AdminSection.operations =>
          'Review leave requests, batch capacity updates, and content checks',
      };

  IconData get icon => switch (this) {
        AdminSection.overview => Icons.space_dashboard_outlined,
        AdminSection.staff => Icons.people_alt_outlined,
        AdminSection.courses => Icons.menu_book_outlined,
        AdminSection.operations => Icons.checklist_outlined,
      };

  IconData get activeIcon => switch (this) {
        AdminSection.overview => Icons.space_dashboard_rounded,
        AdminSection.staff => Icons.people_alt_rounded,
        AdminSection.courses => Icons.menu_book_rounded,
        AdminSection.operations => Icons.checklist_rounded,
      };
}

/// Shared filter chip strip matching the redesigned Bento workspace styling.
class AdminFilterChipStrip extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const AdminFilterChipStrip({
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

/// Compact pill badge used across admin cards.
class AdminPillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;

  const AdminPillBadge({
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

/// Section heading block with optional trailing badge or action.
class AdminSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;

  const AdminSectionHeader({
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

/// Editorial split Bento hero for the Admin Overview tab.
class AdminHeroBanner extends StatelessWidget {
  final int activeStaff;
  final int totalStaff;
  final int activeCourses;
  final int pausedCourses;
  final int pendingOps;
  final int resolvedOps;
  final VoidCallback onReviewQueue;
  final VoidCallback onManageBatches;

  const AdminHeroBanner({
    super.key,
    required this.activeStaff,
    required this.totalStaff,
    required this.activeCourses,
    required this.pausedCourses,
    required this.pendingOps,
    required this.resolvedOps,
    required this.onReviewQueue,
    required this.onManageBatches,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final wide = constraints.maxWidth >= 720;
        final primary = _AdminHeroPrimary(
          activeStaff: activeStaff,
          activeCourses: activeCourses,
          pendingOps: pendingOps,
          onReviewQueue: onReviewQueue,
          onManageBatches: onManageBatches,
        );
        final readiness = _AdminHeroReadiness(
          activeStaff: activeStaff,
          totalStaff: totalStaff,
          activeCourses: activeCourses,
          pausedCourses: pausedCourses,
          pendingOps: pendingOps,
          resolvedOps: resolvedOps,
        );

        if (!wide) {
          return Column(
            children: [
              primary,
              const SizedBox(height: 12),
              readiness,
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 7, child: primary),
              const SizedBox(width: 14),
              Expanded(flex: 4, child: readiness),
            ],
          ),
        );
      },
    );
  }
}

class _AdminHeroPrimary extends StatelessWidget {
  final int activeStaff;
  final int activeCourses;
  final int pendingOps;
  final VoidCallback onReviewQueue;
  final VoidCallback onManageBatches;

  const _AdminHeroPrimary({
    required this.activeStaff,
    required this.activeCourses,
    required this.pendingOps,
    required this.onReviewQueue,
    required this.onManageBatches,
  });

  @override
  Widget build(BuildContext context) {
    final hasPending = pendingOps > 0;
    final badgeColor = hasPending ? AppTheme.amber : AppTheme.emerald;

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
            top: -32,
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
                      color: badgeColor.withAlpha(36),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: badgeColor.withAlpha(110)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasPending
                              ? Icons.pending_actions_rounded
                              : Icons.verified_rounded,
                          size: 13,
                          color: badgeColor,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          hasPending
                              ? '$pendingOps PENDING APPROVAL${pendingOps == 1 ? '' : 'S'}'
                              : 'ALL OPERATIONS CLEAR',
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
                      '$activeStaff staff active · $activeCourses live batches',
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
                'Admin Operations Overview',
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
                'Coordinate faculty availability, pause or reopen enrollment batches, and resolve pending requests across GreenField Institute.',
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
                    onPressed: onReviewQueue,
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
                    icon: const Icon(Icons.checklist_rounded, size: 17),
                    label: Text(
                      'Review Queue',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onManageBatches,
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
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: Text(
                      'Manage Batches',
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

class _AdminHeroReadiness extends StatelessWidget {
  final int activeStaff;
  final int totalStaff;
  final int activeCourses;
  final int pausedCourses;
  final int pendingOps;
  final int resolvedOps;

  const _AdminHeroReadiness({
    required this.activeStaff,
    required this.totalStaff,
    required this.activeCourses,
    required this.pausedCourses,
    required this.pendingOps,
    required this.resolvedOps,
  });

  @override
  Widget build(BuildContext context) {
    final totalOps = pendingOps + resolvedOps;
    final pct = totalOps == 0 ? 100 : ((resolvedOps / totalOps) * 100).round();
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
                      valueColor: AlwaysStoppedAnimation<Color>(
                        pendingOps == 0
                            ? AppTheme.emerald
                            : AppTheme.periwinkleDark,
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
                      'QUEUE HEALTH',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.periwinkleDark,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ops Readiness',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$resolvedOps/$totalOps resolved',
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
                  child: _MiniOpsMetric(
                    label: 'Staff',
                    value: '$activeStaff/$totalStaff',
                    color: AppTheme.periwinkleDark,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                Expanded(
                  child: _MiniOpsMetric(
                    label: 'Open',
                    value: '$activeCourses',
                    color: AppTheme.emerald,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                Expanded(
                  child: _MiniOpsMetric(
                    label: 'Paused',
                    value: '$pausedCourses',
                    color: pausedCourses > 0 ? AppTheme.rose : AppTheme.muted,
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

class _MiniOpsMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniOpsMetric({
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

/// Declarative metric item for Bento KPI grids.
typedef AdminKpiItem = ({
  String label,
  String value,
  String? delta,
  IconData icon,
  Color color,
  bool positive,
});

/// Responsive Bento KPI grid with overflow-safe Flexible delta pills.
class AdminKpiGrid extends StatelessWidget {
  final List<AdminKpiItem> items;
  final int desktopColumns;

  const AdminKpiGrid({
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
              SizedBox(width: width, child: _AdminBentoKpiCard(item: item)),
          ],
        );
      },
    );
  }
}

class _AdminBentoKpiCard extends StatelessWidget {
  final AdminKpiItem item;

  const _AdminBentoKpiCard({required this.item});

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

/// Elevated operation item card with left status accent stripe.
class AdminOperationCard extends StatelessWidget {
  final String title;
  final String detail;
  final bool isPending;
  final VoidCallback? onResolve;

  const AdminOperationCard({
    super.key,
    required this.title,
    required this.detail,
    required this.isPending,
    this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    final color = isPending ? AppTheme.amberFg : AppTheme.emerald;
    final icon = isPending
        ? Icons.pending_actions_rounded
        : Icons.check_circle_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPending
              ? AppTheme.amber.withAlpha(70)
              : AppTheme.ink.withAlpha(9),
        ),
      ),
      child: LayoutBuilder(
        builder: (ctx, c) {
          final stackAction = c.maxWidth < 420;
          final info = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withAlpha(18),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final action = isPending
              ? ElevatedButton.icon(
                  onPressed: onResolve,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.navy,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Resolve'),
                )
              : const AdminPillBadge(
                  label: 'Resolved',
                  color: AppTheme.emerald,
                  icon: Icons.verified_rounded,
                );

          return IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(18),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: stackAction
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              info,
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: action,
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: info),
                              const SizedBox(width: 12),
                              action,
                            ],
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Redesigned coordinator & staff directory card with status selector.
class AdminStaffCard extends StatelessWidget {
  final Coordinator coordinator;
  final ValueChanged<String> onStatusChanged;

  const AdminStaffCard({
    super.key,
    required this.coordinator,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = coordinator;
    final statusColor = switch (c.status) {
      'Active' => AppTheme.emerald,
      'On Leave' => AppTheme.amberFg,
      'Suspended' => AppTheme.rose,
      _ => AppTheme.muted,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: LayoutBuilder(
        builder: (ctx, constraints) {
          final compact = constraints.maxWidth < 500;
          final avatar = Stack(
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
                  c.avatar,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          );

          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    c.name,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  AdminPillBadge(label: c.status, color: statusColor),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                c.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StaffMetaChip(
                    icon: Icons.menu_book_outlined,
                    label: '${c.coursesCount} courses',
                  ),
                  _StaffMetaChip(
                    icon: Icons.people_outline_rounded,
                    label: '${c.studentsCount} students',
                  ),
                  _StaffMetaChip(
                    icon: Icons.event_busy_outlined,
                    label: '${c.leavesTaken}/${c.leavesTotal} leaves',
                  ),
                ],
              ),
            ],
          );

          final dropdown = Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withAlpha(14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: statusColor.withAlpha(55)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: c.status,
                isDense: true,
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: statusColor,
                ),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
                items: ['Active', 'On Leave', 'Suspended']
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(
                          s,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (next) {
                  if (next != null) onStatusChanged(next);
                },
              ),
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatar,
                    const SizedBox(width: 12),
                    Expanded(child: details),
                  ],
                ),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerRight, child: dropdown),
              ],
            );
          }

          return Row(
            children: [
              avatar,
              const SizedBox(width: 14),
              Expanded(child: details),
              const SizedBox(width: 12),
              dropdown,
            ],
          );
        },
      ),
    );
  }
}

class _StaffMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StaffMetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.creamDark,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: AppTheme.inkSoft),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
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

/// Redesigned course & batch enrollment control card.
class AdminBatchCard extends StatelessWidget {
  final Course course;
  final bool isPaused;
  final VoidCallback onTogglePause;

  const AdminBatchCard({
    super.key,
    required this.course,
    required this.isPaused,
    required this.onTogglePause,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppTheme.categoryColors(course.category);
    final bg = palette.$1;
    final fg = palette.$2;
    final statusColor = isPaused ? AppTheme.rose : AppTheme.emerald;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPaused
              ? AppTheme.rose.withAlpha(70)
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
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            course.emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  AdminPillBadge(
                                    label: course.category,
                                    color: fg,
                                    backgroundColor: bg,
                                  ),
                                  AdminPillBadge(
                                    label: isPaused ? 'Paused' : 'Open',
                                    color: statusColor,
                                    icon: isPaused
                                        ? Icons.pause_circle_outline_rounded
                                        : Icons.check_circle_outline_rounded,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                course.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.ink,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      children: [
                        _StaffMetaChip(
                          icon: Icons.person_outline_rounded,
                          label: course.instructor,
                        ),
                        _StaffMetaChip(
                          icon: Icons.people_outline_rounded,
                          label: '${course.students} students',
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: isPaused
                          ? ElevatedButton.icon(
                              onPressed: onTogglePause,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.emerald,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: const Text('Reopen Enrollment'),
                            )
                          : OutlinedButton.icon(
                              onPressed: onTogglePause,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.navy,
                                side: BorderSide(
                                  color: AppTheme.ink.withAlpha(22),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.pause_circle_outline_rounded,
                                size: 17,
                              ),
                              label: const Text('Pause Batch'),
                            ),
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
