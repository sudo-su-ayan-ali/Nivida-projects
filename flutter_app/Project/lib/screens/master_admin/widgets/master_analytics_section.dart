import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'donut_breakdown_card.dart';
import 'master_admin_components.dart';

class MasterAnalyticsSection extends StatelessWidget {
  const MasterAnalyticsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final expenseSources = expenses
        .map(
          (e) => RevenueSource(
            label: e.label,
            amount: e.amount,
            percentage: e.percentage,
            color: e.color,
          ),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Analytics',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppTheme.ink,
                letterSpacing: -0.02,
              ),
            ),
            const MasterPillBadge(
              label: '84% net margin',
              color: AppTheme.emerald,
              icon: Icons.trending_up_rounded,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Revenue sources, operating expenses, and profitability breakdown',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 18),
        const MasterKpiGrid(
          desktopColumns: 3,
          items: [
            (
              label: 'Total Revenue',
              value: '₹58.8L',
              delta: '+12.4%',
              icon: Icons.account_balance_wallet_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'Total Expenses',
              value: '₹9.4L',
              delta: '+5.2%',
              icon: Icons.money_off_rounded,
              color: AppTheme.rose,
              positive: false,
            ),
            (
              label: 'Net Profit',
              value: '₹49.4L',
              delta: '+14.1%',
              icon: Icons.savings_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
          ],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (ctx, c) {
            final isWide = c.maxWidth >= 820;
            final rev = DonutBreakdownCard(
              title: 'Revenue by Source',
              sources: revenueSources,
            );
            final exp = DonutBreakdownCard(
              title: 'Expenses Breakdown',
              sources: expenseSources,
            );
            if (!isWide) {
              return Column(
                children: [
                  rev,
                  const SizedBox(height: 18),
                  exp,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: rev),
                const SizedBox(width: 18),
                Expanded(child: exp),
              ],
            );
          },
        ),
      ],
    );
  }
}
