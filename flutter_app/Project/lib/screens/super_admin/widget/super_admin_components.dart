import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

/// Compact pill badge used across Super Admin cards and headers.
class SuperPillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final IconData? icon;

  const SuperPillBadge({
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

/// Shared filter chip strip matching the redesigned Bento workspace styling.
class SuperFilterChipStrip extends StatelessWidget {
  final List<({String value, String label})> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const SuperFilterChipStrip({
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
              option.label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color:
                    selected == option.value ? Colors.white : AppTheme.inkSoft,
              ),
            ),
            selected: selected == option.value,
            showCheckmark: false,
            backgroundColor: Colors.white,
            selectedColor: AppTheme.navy,
            side: BorderSide(
              color: selected == option.value
                  ? AppTheme.navy
                  : AppTheme.ink.withAlpha(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            onSelected: (_) => onSelected(option.value),
          ),
      ],
    );
  }
}

/// Declarative metric item for Super Admin Bento KPI grids.
typedef SuperKpiItem = ({
  String label,
  String value,
  String? delta,
  IconData icon,
  Color color,
  bool positive,
});

/// Responsive Bento KPI grid with overflow-safe Flexible delta pills.
class SuperKpiGrid extends StatelessWidget {
  final List<SuperKpiItem> items;
  final int desktopColumns;

  const SuperKpiGrid({
    super.key,
    required this.items,
    this.desktopColumns = 3,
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
              SizedBox(width: width, child: _SuperBentoKpiCard(item: item)),
          ],
        );
      },
    );
  }
}

class _SuperBentoKpiCard extends StatelessWidget {
  final SuperKpiItem item;

  const _SuperBentoKpiCard({required this.item});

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
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              item.value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppTheme.ink,
                height: 1.05,
                letterSpacing: -0.02,
              ),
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

/// Editorial split Bento hero for the Super Admin Platform Overview tab.
class SuperHeroBanner extends StatelessWidget {
  final int activeOrgs;
  final int pendingApprovals;
  final int totalOrgs;
  final String totalRevenue;
  final VoidCallback onReviewApprovals;
  final VoidCallback onViewOrganizations;

  const SuperHeroBanner({
    super.key,
    required this.activeOrgs,
    required this.pendingApprovals,
    required this.totalOrgs,
    required this.totalRevenue,
    required this.onReviewApprovals,
    required this.onViewOrganizations,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final wide = constraints.maxWidth >= 720;
        final primary = _SuperHeroPrimary(
          activeOrgs: activeOrgs,
          pendingApprovals: pendingApprovals,
          totalRevenue: totalRevenue,
          onReviewApprovals: onReviewApprovals,
          onViewOrganizations: onViewOrganizations,
        );
        final pulse = _SuperHeroPulse(
          activeOrgs: activeOrgs,
          pendingApprovals: pendingApprovals,
          totalOrgs: totalOrgs,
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

class _SuperHeroPrimary extends StatelessWidget {
  final int activeOrgs;
  final int pendingApprovals;
  final String totalRevenue;
  final VoidCallback onReviewApprovals;
  final VoidCallback onViewOrganizations;

  const _SuperHeroPrimary({
    required this.activeOrgs,
    required this.pendingApprovals,
    required this.totalRevenue,
    required this.onReviewApprovals,
    required this.onViewOrganizations,
  });

  @override
  Widget build(BuildContext context) {
    final hasPending = pendingApprovals > 0;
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
            right: -30,
            top: -30,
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
                      color: badgeColor.withAlpha(36),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: badgeColor.withAlpha(110)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          hasPending
                              ? Icons.hourglass_top_rounded
                              : Icons.verified_rounded,
                          size: 13,
                          color: badgeColor,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          hasPending
                              ? '$pendingApprovals REQUEST${pendingApprovals == 1 ? '' : 'S'} WAITING'
                              : 'ALL TENANTS VERIFIED',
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
                      '$activeOrgs active orgs · $totalRevenue GMV',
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
                'Platform Overview',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.15,
                  letterSpacing: -0.02,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Monitor organizations, onboard new institutions, track multi-tenant revenue, and configure platform-wide security.',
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
                    onPressed: onReviewApprovals,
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
                    icon: const Icon(Icons.fact_check_rounded, size: 17),
                    label: Text(
                      'Review Requests',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onViewOrganizations,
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
                    icon: const Icon(Icons.business_rounded, size: 17),
                    label: Text(
                      'All Tenants',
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

class _SuperHeroPulse extends StatelessWidget {
  final int activeOrgs;
  final int pendingApprovals;
  final int totalOrgs;

  const _SuperHeroPulse({
    required this.activeOrgs,
    required this.pendingApprovals,
    required this.totalOrgs,
  });

  @override
  Widget build(BuildContext context) {
    final approvedRatio =
        totalOrgs == 0 ? 100 : ((activeOrgs / totalOrgs) * 100).round();
    final ringVal = (approvedRatio / 100).clamp(0.0, 1.0).toDouble();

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
                        AppTheme.mintFg,
                      ),
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Text(
                        '$approvedRatio%',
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
                      'TENANT HEALTH',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.periwinkleDark,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Onboarding Rate',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$activeOrgs of $totalOrgs active',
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
                  child: _MiniPlatformMetric(
                    label: 'Orgs',
                    value: '$totalOrgs',
                    color: AppTheme.periwinkleDark,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                Expanded(
                  child: _MiniPlatformMetric(
                    label: 'Active',
                    value: '$activeOrgs',
                    color: AppTheme.mintFg,
                  ),
                ),
                Container(
                  width: 1,
                  height: 28,
                  color: AppTheme.ink.withAlpha(14),
                ),
                Expanded(
                  child: _MiniPlatformMetric(
                    label: 'Queue',
                    value: '$pendingApprovals',
                    color: pendingApprovals > 0
                        ? AppTheme.amberFg
                        : AppTheme.muted,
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

class _MiniPlatformMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniPlatformMetric({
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
