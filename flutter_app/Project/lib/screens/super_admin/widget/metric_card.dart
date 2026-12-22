import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class MetricCardData {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const MetricCardData({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class MetricCard extends StatelessWidget {
  final MetricCardData data;

  const MetricCard({
    super.key,
    required this.data,
  });

  Color _pastelForAccent(Color color) {
    if (color == AppTheme.violet || color == AppTheme.violetFg) {
      return AppTheme.violetBg;
    }
    if (color == AppTheme.emerald || color == AppTheme.mintFg) {
      return AppTheme.mintBg;
    }
    if (color == AppTheme.amber || color == AppTheme.amberFg) {
      return AppTheme.amberBg;
    }
    if (color == AppTheme.rose || color == AppTheme.coralFg) {
      return AppTheme.coralBg;
    }
    if (color == AppTheme.cyan || color == AppTheme.iceFg) {
      return AppTheme.iceBg;
    }
    return AppTheme.lavender;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _pastelForAccent(data.color),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Icon(data.icon, size: 16, color: data.color),
              ),
              const Spacer(),
              Icon(Icons.trending_up_rounded, size: 14, color: data.color),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            data.value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
              height: 1,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  data.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkSoft,
                  ),
                ),
              ),
              Text(
                data.subtitle,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  color: data.color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}