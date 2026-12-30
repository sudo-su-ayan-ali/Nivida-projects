import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'master_admin_components.dart';

class MasterRevenueChart extends StatelessWidget {
  final List<double> monthlyRevenue;

  const MasterRevenueChart({
    super.key,
    required this.monthlyRevenue,
  });

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final total = monthlyRevenue.fold<double>(0, (s, v) => s + v).round();
    var peakIdx = 0;
    for (var i = 1; i < monthlyRevenue.length; i++) {
      if (monthlyRevenue[i] > monthlyRevenue[peakIdx]) peakIdx = i;
    }
    final peakMonth =
        peakIdx < _months.length ? _months[peakIdx] : 'Dec';
    final peakValue =
        monthlyRevenue.isEmpty ? 0 : monthlyRevenue[peakIdx].round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Platform Revenue',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Monthly platform revenue trend across all cohorts',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  MasterPillBadge(
                    label: 'Annual ${formatINR(total)}',
                    color: AppTheme.periwinkleDark,
                    backgroundColor: AppTheme.lavender,
                  ),
                  MasterPillBadge(
                    label: 'Peak $peakMonth · ${formatINR(peakValue)}',
                    color: AppTheme.emerald,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 260,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: 100000,
                alignment: BarChartAlignment.spaceAround,
                groupsSpace: 8,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25000,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: AppTheme.ink.withAlpha(8),
                    strokeWidth: 1,
                    dashArray: const [4, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 48,
                      interval: 25000,
                      getTitlesWidget: (value, meta) {
                        final text = value == 0
                            ? '₹0'
                            : '₹${(value / 1000).toInt()}K';
                        return Text(
                          text,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            color: AppTheme.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= _months.length) {
                          return const SizedBox();
                        }
                        final isPeak = index == peakIdx;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _months[index],
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              color: isPeak
                                  ? AppTheme.periwinkleDark
                                  : AppTheme.muted,
                              fontWeight:
                                  isPeak ? FontWeight.w800 : FontWeight.w500,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(
                  monthlyRevenue.length,
                  (index) {
                    final isPeak = index == peakIdx;
                    return BarChartGroupData(
                      x: index,
                      barsSpace: 0,
                      barRods: [
                        BarChartRodData(
                          toY: monthlyRevenue[index],
                          width: 18,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: isPeak
                                ? const [
                                    AppTheme.navy,
                                    AppTheme.periwinkleDark,
                                  ]
                                : const [
                                    AppTheme.periwinkle,
                                    AppTheme.violetFg,
                                  ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final m = group.x < _months.length
                          ? _months[group.x]
                          : '';
                      return BarTooltipItem(
                        '$m · ${formatINR(rod.toY.toInt())}',
                        GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
