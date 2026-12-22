import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/shared_widgets.dart';
import 'metric_card.dart';
import 'organization_table.dart';
import 'page_heading.dart';
import 'revenue_bar_chart.dart';

class DashboardSection extends StatelessWidget {
  final List<double> monthlyRevenue;
  final VoidCallback onViewAllMasterAdmins;

  const DashboardSection({
    super.key,
    required this.monthlyRevenue,
    required this.onViewAllMasterAdmins,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = platformMetrics;
    final cards = [
      MetricCardData(
        title: 'Platform Revenue',
        value: formatINR(metrics.totalRevenue),
        subtitle: '+12.4% this year',
        icon: Icons.account_balance_wallet_rounded,
        color: AppTheme.violetFg,
      ),
      MetricCardData(
        title: 'Active Tenants',
        value: '${metrics.activeOrgs}',
        subtitle: 'Operational organizations',
        icon: Icons.business_rounded,
        color: AppTheme.mintFg,
      ),
      MetricCardData(
        title: 'Pending Approvals',
        value: '${metrics.pendingApprovals}',
        subtitle: 'Requires attention',
        icon: Icons.hourglass_top_rounded,
        color: AppTheme.amberFg,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Platform Overview',
          subtitle: 'Monitor organizations, revenue and platform activity.',
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 760) {
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: cards
                    .map(
                      (card) => SizedBox(
                        width: (constraints.maxWidth - 12) / 2,
                        child: MetricCard(data: card),
                      ),
                    )
                    .toList(),
              );
            }

            return Row(
              children: cards.asMap().entries.map((entry) {
                final isLast = entry.key == cards.length - 1;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: isLast ? 0 : 12),
                    child: MetricCard(data: entry.value),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 20),
        RevenueBarChart(monthlyRevenue: monthlyRevenue),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(
              child: PageHeading(
                title: 'Master Admin Organizations',
                subtitle: 'Organizations currently registered on the platform.',
              ),
            ),
            TextButton(
              onPressed: onViewAllMasterAdmins,
              child: Text(
                'View all',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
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