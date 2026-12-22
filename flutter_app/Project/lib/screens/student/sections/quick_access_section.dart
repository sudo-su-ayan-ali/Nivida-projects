
import 'package:flutter/material.dart';
import 'package:shikshahub/theme/app_theme.dart';

import 'package:shikshahub/screens/student/widget/quick_access.dart';
import 'package:shikshahub/screens/student/widget/section_title.dart';


class QuickAccessSection extends StatelessWidget {
  const QuickAccessSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(
          title: 'Quick Access',
          subtitle: 'Everything you need to keep learning',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            QuickAccessCard(
              title: 'My Courses',
              icon: Icons.menu_book,
              backgroundColor: AppTheme.skyBg,
              iconColor: AppTheme.skyFg,
            ),
            QuickAccessCard(
              title: 'Assignments',
              icon: Icons.assignment,
              backgroundColor: AppTheme.yellowBg,
              iconColor: AppTheme.yellowFg,
            ),
            QuickAccessCard(
              title: 'Live Workshops',
              icon: Icons.video_camera_front,
              backgroundColor: AppTheme.mintBg,
              iconColor: AppTheme.mintFg,
            ),
            QuickAccessCard(
              title: 'My Progress',
              icon: Icons.bar_chart,
              backgroundColor: AppTheme.violetBg,
              iconColor: AppTheme.violetFg,
            ),
          ],
        ),
      ],
    );
  }
}
