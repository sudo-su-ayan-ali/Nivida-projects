import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'coordinator_detail_card.dart';

class MasterCoordinatorsSection extends StatelessWidget {
  final VoidCallback onInviteCoordinator;
  final ValueChanged<Coordinator> onProcessPayout;

  const MasterCoordinatorsSection({
    super.key,
    required this.onInviteCoordinator,
    required this.onProcessPayout,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Coordinators',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.02,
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
        const SizedBox(height: 4),
        Text(
          'Manage coordinators, their courses, payouts, and leaves',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 20),
        ...coordinators.map(
          (coordinator) => CoordinatorDetailCard(
            coordinator: coordinator,
            onProcessPayout: () => onProcessPayout(coordinator),
          ),
        ),
      ],
    );
  }
}