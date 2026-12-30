import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';
import 'page_heading.dart';
import 'revenue_bar_chart.dart';
import 'super_admin_components.dart';

class AnalyticsSection extends StatelessWidget {
  final List<double> monthlyRevenue;

  const AnalyticsSection({
    super.key,
    required this.monthlyRevenue,
  });

  static const List<String> _fullMonths = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    final total = monthlyRevenue.fold<double>(0, (s, v) => s + v).round();
    final avg =
        monthlyRevenue.isEmpty ? 0 : (total / monthlyRevenue.length).round();
    final peak = monthlyRevenue.isEmpty
        ? 0
        : monthlyRevenue.reduce((a, b) => a > b ? a : b).round();

    final breakdownCard = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Revenue Breakdown',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Monthly platform revenue details.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < monthlyRevenue.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  SizedBox(
                    width: 86,
                    child: Text(
                      _fullMonths[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkSoft,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (monthlyRevenue[i] / 100000)
                            .clamp(0.0, 1.0)
                            .toDouble(),
                        minHeight: 7,
                        backgroundColor: AppTheme.creamDark,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.violetFg,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 60,
                    child: Text(
                      '₹${(monthlyRevenue[i] / 1000).toInt()}K',
                      textAlign: TextAlign.right,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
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
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Analytics',
          subtitle: 'Detailed platform performance and revenue analytics.',
        ),
        const SizedBox(height: 18),
        SuperKpiGrid(
          desktopColumns: 3,
          items: [
            (
              label: 'Annual Revenue',
              value: formatINR(total),
              delta: '+12.4%',
              icon: Icons.account_balance_wallet_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'Monthly Average',
              value: formatINR(avg),
              delta: 'Run rate',
              icon: Icons.show_chart_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Peak Month',
              value: formatINR(peak),
              delta: 'Best',
              icon: Icons.emoji_events_rounded,
              color: AppTheme.violetFg,
              positive: true,
            ),
          ],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (ctx, c) {
            final isWide = c.maxWidth >= 960;
            final chart = RevenueBarChart(monthlyRevenue: monthlyRevenue);
            if (!isWide) {
              return Column(
                children: [
                  chart,
                  const SizedBox(height: 18),
                  breakdownCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: chart),
                const SizedBox(width: 18),
                Expanded(flex: 5, child: breakdownCard),
              ],
            );
          },
        ),
      ],
    );
  }
}
