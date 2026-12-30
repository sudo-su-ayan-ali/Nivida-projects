import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'organization_table.dart';
import 'page_heading.dart';
import 'revenue_bar_chart.dart';
import 'super_admin_components.dart';

class DashboardSection extends StatelessWidget {
  final List<double> monthlyRevenue;
  final VoidCallback onViewAllMasterAdmins;
  final VoidCallback onOpenApprovals;

  const DashboardSection({
    super.key,
    required this.monthlyRevenue,
    required this.onViewAllMasterAdmins,
    required this.onOpenApprovals,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = platformMetrics;
    final pendingCount =
        tenants.where((t) => t.status == TenantStatus.pending).length;
    final activeCount =
        tenants.where((t) => t.status == TenantStatus.approved).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SuperHeroBanner(
          activeOrgs: activeCount,
          pendingApprovals: pendingCount,
          totalOrgs: tenants.length,
          totalRevenue: formatINR(metrics.totalRevenue),
          onReviewApprovals: onOpenApprovals,
          onViewOrganizations: onViewAllMasterAdmins,
        ),
        const SizedBox(height: 18),
        SuperKpiGrid(
          desktopColumns: 3,
          items: [
            (
              label: 'Platform Revenue',
              value: formatINR(metrics.totalRevenue),
              delta: '+12.4%',
              icon: Icons.account_balance_wallet_rounded,
              color: AppTheme.violetFg,
              positive: true,
            ),
            (
              label: 'Active Tenants',
              value: '${metrics.activeOrgs}',
              delta: 'Live',
              icon: Icons.business_rounded,
              color: AppTheme.mintFg,
              positive: true,
            ),
            (
              label: 'Pending Approvals',
              value: '${metrics.pendingApprovals}',
              delta: metrics.pendingApprovals == 0 ? 'Clear' : 'Review',
              icon: Icons.hourglass_top_rounded,
              color: AppTheme.amberFg,
              positive: metrics.pendingApprovals == 0,
            ),
          ],
        ),
        const SizedBox(height: 22),
        RevenueBarChart(monthlyRevenue: monthlyRevenue),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: PageHeading(
                title: 'Master Admin Organizations',
                subtitle: 'Organizations currently registered on the platform.',
              ),
            ),
            TextButton.icon(
              onPressed: onViewAllMasterAdmins,
              icon: const Icon(Icons.arrow_forward_rounded, size: 15),
              label: Text(
                'View all',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.periwinkleDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OrganizationTable(tenantList: tenants),
      ],
    );
  }
}
