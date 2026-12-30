import 'package:flutter/material.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'coordinator_courses_table.dart';
import 'coordinator_overview_card.dart';
import 'master_admin_components.dart';
import 'master_revenue_chart.dart';

class MasterDashboardSection extends StatelessWidget {
  final List<double> monthlyRevenue;
  final VoidCallback onInviteCoordinator;
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenAnalytics;

  const MasterDashboardSection({
    super.key,
    required this.monthlyRevenue,
    required this.onInviteCoordinator,
    required this.onOpenCourses,
    required this.onOpenAnalytics,
  });

  @override
  Widget build(BuildContext context) {
    final activeCoordinators =
        coordinators.where((c) => c.status == 'Active').length;
    final paidCount =
        coordinators.where((c) => c.payoutStatus == 'Paid').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MasterHeroBanner(
          coordinatorCount: coordinators.length,
          activeCoordinators: activeCoordinators,
          courseCount: courses.length,
          paidCount: paidCount,
          onOpenCourses: onOpenCourses,
          onOpenAnalytics: onOpenAnalytics,
        ),
        const SizedBox(height: 18),
        const MasterKpiGrid(
          items: [
            (
              label: 'Total Revenue',
              value: '₹23.4L',
              delta: '+12.4%',
              icon: Icons.payments_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'Active Students',
              value: '1,934',
              delta: '+8.2%',
              icon: Icons.people_alt_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Total Courses',
              value: '48',
              delta: '+6',
              icon: Icons.menu_book_rounded,
              color: AppTheme.amberFg,
              positive: true,
            ),
            (
              label: 'Coordinators',
              value: '6',
              delta: '+1',
              icon: Icons.supervised_user_circle_rounded,
              color: AppTheme.violet,
              positive: true,
            ),
          ],
        ),
        const SizedBox(height: 22),
        MasterRevenueChart(monthlyRevenue: monthlyRevenue),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (ctx, c) {
            final isWide = c.maxWidth >= 980;
            final table = CoordinatorCoursesTable(coordinatorList: coordinators);
            final team = CoordinatorsOverviewCard(
              coordinatorList: coordinators,
              onInviteCoordinator: onInviteCoordinator,
            );
            if (!isWide) {
              return Column(
                children: [
                  table,
                  const SizedBox(height: 18),
                  team,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: table),
                const SizedBox(width: 18),
                Expanded(flex: 5, child: team),
              ],
            );
          },
        ),
      ],
    );
  }
}
