import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

class DonutBreakdownCard extends StatelessWidget {
  final String title;
  final List<RevenueSource> sources;

  const DonutBreakdownCard({
    super.key,
    required this.title,
    required this.sources,
  });

  @override
  Widget build(BuildContext context) {
    final totalAmount = sources.fold(0, (sum, item) => sum + item.amount);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: SizedBox(
              width: 180,
              height: 180,
              child: CustomPaint(
                size: const Size(180, 180),
                painter: _DonutChartPainter(
                  sources: sources,
                  totalAmount: totalAmount,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          ...sources.map(
            (source) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: source.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              source.label,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.ink,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              formatINR(source.amount),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: source.percentage / 100,
                            minHeight: 6,
                            backgroundColor: AppTheme.ink.withAlpha(8),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              source.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${source.percentage.toStringAsFixed(1)}%',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<RevenueSource> sources;
  final int totalAmount;

  const _DonutChartPainter({
    required this.sources,
    required this.totalAmount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final innerRadius = radius * 0.6;
    final totalPct = sources.fold(0.0, (sum, item) => sum + item.percentage);

    double startAngle = -math.pi / 2;
    for (final source in sources) {
      final sweepAngle =
          totalPct == 0 ? 0.0 : (source.percentage / totalPct) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        Paint()..color = source.color,
      );
      startAngle += sweepAngle;
    }

    canvas.drawCircle(center, innerRadius, Paint()..color = Colors.white);

    final amountPainter = TextPainter(
      text: TextSpan(
        text: formatINR(totalAmount),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: AppTheme.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    amountPainter.paint(
      canvas,
      Offset(
        center.dx - amountPainter.width / 2,
        center.dy - amountPainter.height / 2 - 8,
      ),
    );

    final labelPainter = TextPainter(
      text: TextSpan(
        text: 'Total',
        style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelPainter.paint(
      canvas,
      Offset(center.dx - labelPainter.width / 2, center.dy + 4),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.sources != sources ||
        oldDelegate.totalAmount != totalAmount;
  }
}