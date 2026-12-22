import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';
import 'donut_breakdown_card.dart';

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
        Text(
          'Analytics',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Revenue and expense breakdown',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 700 ? 3 : 1;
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
                    value: '₹58.8L',
                    delta: '+12.4%',
                    icon: Icons.account_balance_wallet_rounded,
                    iconColor: AppTheme.emerald,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: const StatCard(
                    label: 'Total Expenses',
                    value: '₹9.4L',
                    delta: '+5.2%',
                    icon: Icons.money_off_rounded,
                    iconColor: AppTheme.rose,
                    positive: false,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: const StatCard(
                    label: 'Net Profit',
                    value: '₹49.4L',
                    delta: '+14.1%',
                    icon: Icons.savings_rounded,
                    iconColor: AppTheme.periwinkleDark,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        DonutBreakdownCard(
          title: 'Revenue by Source',
          sources: revenueSources,
        ),
        const SizedBox(height: 24),
        DonutBreakdownCard(
          title: 'Expenses Breakdown',
          sources: expenseSources,
        ),
      ],
    );
  }
}