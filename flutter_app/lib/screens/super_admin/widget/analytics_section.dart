import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import 'page_heading.dart';
import 'revenue_bar_chart.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Analytics',
          subtitle: 'Detailed platform performance and revenue analytics.',
        ),
        const SizedBox(height: 18),
        RevenueBarChart(monthlyRevenue: monthlyRevenue),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.ink.withAlpha(8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Revenue Breakdown',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Monthly platform revenue details.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 9,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 14),
              ...List.generate(monthlyRevenue.length, (index) {
                final amount = monthlyRevenue[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: Text(
                          _fullMonths[index],
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            color: AppTheme.inkSoft,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: amount / 100000,
                            minHeight: 6,
                            backgroundColor: AppTheme.creamDark,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppTheme.violetFg,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 75,
                        child: Text(
                          '₹${(amount / 1000).toInt()}K',
                          textAlign: TextAlign.right,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}