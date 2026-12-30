import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';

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
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: SizedBox(
              width: 176,
              height: 176,
              child: CustomPaint(
                size: const Size(176, 176),
                painter: _DonutChartPainter(
                  sources: sources,
                  totalAmount: totalAmount,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          for (final source in sources)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: source.color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                source.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatINR(source.amount),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (source.percentage / 100)
                                .clamp(0.0, 1.0)
                                .toDouble(),
                            minHeight: 6,
                            backgroundColor: AppTheme.creamDark,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              source.color,
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${source.percentage.toStringAsFixed(1)}% of total',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
    final innerRadius = radius * 0.64;
    final totalPct = sources.fold(0.0, (sum, item) => sum + item.percentage);

    double startAngle = -math.pi / 2;
    final dividerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    for (final source in sources) {
      final sweepAngle =
          totalPct == 0 ? 0.0 : (source.percentage / totalPct) * 2 * math.pi;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        true,
        Paint()..color = source.color,
      );
      canvas.drawArc(rect, startAngle, sweepAngle, true, dividerPaint);
      startAngle += sweepAngle;
    }

    canvas.drawCircle(center, innerRadius, Paint()..color = Colors.white);

    final amountPainter = TextPainter(
      text: TextSpan(
        text: formatINR(totalAmount),
        style: GoogleFonts.plusJakartaSans(
          fontSize: 14.5,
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
        center.dy - amountPainter.height / 2 - 7,
      ),
    );

    final labelPainter = TextPainter(
      text: TextSpan(
        text: 'Total',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppTheme.muted,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelPainter.paint(
      canvas,
      Offset(center.dx - labelPainter.width / 2, center.dy + 6),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.sources != sources ||
        oldDelegate.totalAmount != totalAmount;
  }
}
