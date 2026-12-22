import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';

class CoordinatorsOverviewCard extends StatelessWidget {
  final List<Coordinator> coordinatorList;
  final VoidCallback onInviteCoordinator;

  const CoordinatorsOverviewCard({
    super.key,
    required this.coordinatorList,
    required this.onInviteCoordinator,
  });

  @override
  Widget build(BuildContext context) {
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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Coordinators',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              ElevatedButton.icon(
                onPressed: onInviteCoordinator,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                label: const Text('Invite Coordinator'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...coordinatorList.take(4).map((c) => _buildMiniCard(c)),
        ],
      ),
    );
  }

  Widget _buildMiniCard(Coordinator c) {
    final payoutColor = switch (c.payoutStatus) {
      'Paid' => AppTheme.emerald,
      'Pending' => AppTheme.amber,
      'Processing' => AppTheme.periwinkleDark,
      _ => AppTheme.muted,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.creamDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.periwinkle, AppTheme.lavender],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              c.avatar,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                Text(
                  '${c.email} · ${c.coursesCount} courses · ${c.studentsCount} students',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: payoutColor.withAlpha(15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.payments_outlined, size: 12, color: payoutColor),
                const SizedBox(width: 4),
                Text(
                  c.payoutStatus,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: payoutColor,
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