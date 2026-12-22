import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/shared_widgets.dart';
import 'organization_table.dart';
import 'page_heading.dart';

class MasterAdminsSection extends StatelessWidget {
  const MasterAdminsSection({super.key});

  int get _totalLearners {
    return tenants.fold(0, (sum, tenant) => sum + (tenant.seats * 8));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Master Admins',
          subtitle: 'Manage organizations and their platform activity.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _MiniSummaryCard(
                title: 'Organizations',
                value: '${tenants.length}',
                icon: Icons.business_outlined,
                color: AppTheme.periwinkleDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniSummaryCard(
                title: 'Learners',
                value: '$_totalLearners',
                icon: Icons.groups_outlined,
                color: AppTheme.mintFg,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniSummaryCard(
                title: 'Revenue',
                value: formatINR(platformMetrics.totalRevenue),
                icon: Icons.payments_outlined,
                color: AppTheme.violetFg,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const PageHeading(
          title: 'All Organizations',
          subtitle: 'Organization-level information and revenue.',
        ),
        const SizedBox(height: 12),
        OrganizationTable(tenantList: tenants),
      ],
    );
  }
}

class _MiniSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniSummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  Color _backgroundFor(Color accent) {
    if (accent == AppTheme.violetFg) return AppTheme.violetBg;
    if (accent == AppTheme.mintFg) return AppTheme.mintBg;
    if (accent == AppTheme.amberFg) return AppTheme.amberBg;
    if (accent == AppTheme.coralFg) return AppTheme.coralBg;
    return AppTheme.lavender;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: _backgroundFor(color),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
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