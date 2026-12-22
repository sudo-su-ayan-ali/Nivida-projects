import 'package:flutter/material.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';
import 'coordinator_courses_table.dart';
import './coordinator_overview_card.dart';
import 'master_revenue_chart.dart';

class MasterDashboardSection extends StatelessWidget {
  final List<double> monthlyRevenue;
  final VoidCallback onInviteCoordinator;

  const MasterDashboardSection({
    super.key,
    required this.monthlyRevenue,
    required this.onInviteCoordinator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 700 ? 4 : 2;
            const spacing = 14.0;
            final width =
                (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: width,
                  child: const StatCard(
                    label: 'Total Revenue',
                    value: '₹23.4L',
                    delta: '+12.4%',
                    icon: Icons.payments_rounded,
                    iconColor: AppTheme.emerald,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: const StatCard(
                    label: 'Active Students',
                    value: '1,934',
                    delta: '+8.2%',
                    icon: Icons.people_alt_rounded,
                    iconColor: AppTheme.periwinkleDark,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: const StatCard(
                    label: 'Total Courses',
                    value: '48',
                    delta: '+6',
                    icon: Icons.menu_book_rounded,
                    iconColor: AppTheme.amber,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: const StatCard(
                    label: 'Coordinators',
                    value: '6',
                    delta: '+1',
                    icon: Icons.supervised_user_circle_rounded,
                    iconColor: AppTheme.violet,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        MasterRevenueChart(monthlyRevenue: monthlyRevenue),
        const SizedBox(height: 24),
        CoordinatorCoursesTable(coordinatorList: coordinators),
        const SizedBox(height: 24),
        CoordinatorsOverviewCard(
          coordinatorList: coordinators,
          onInviteCoordinator: onInviteCoordinator,
        ),
      ],
    );
  }
}