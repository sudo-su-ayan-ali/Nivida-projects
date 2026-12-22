
import 'package:flutter/material.dart';
import 'package:shikshahub/theme/app_theme.dart';

import 'package:shikshahub/screens/student/widget/section_title.dart';
import 'package:shikshahub/screens/student/widget/upcoming_item.dart';

class UpcomingSection extends StatelessWidget {
  const UpcomingSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(
          title: 'Upcoming',
          subtitle: 'Your next learning activities',
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              UpcomingItem(
                title: 'Physics Live Workshop',
                date: 'Tomorrow · 5:00 PM',
                icon: Icons.video_camera_front,
                backgroundColor: AppTheme.skyBg,
                iconColor: AppTheme.skyFg,
              ),
              const Divider(height: 1),
              UpcomingItem(
                title: 'Chemistry Assignment',
                date: 'Friday · Due 11:59 PM',
                icon: Icons.assignment,
                backgroundColor: AppTheme.yellowBg,
                iconColor: AppTheme.yellowFg,
              ),
              const Divider(height: 1),
              UpcomingItem(
                title: 'Mathematics Quiz',
                date: 'Saturday · 10:00 AM',
                icon: Icons.quiz,
                backgroundColor: AppTheme.mintBg,
                iconColor: AppTheme.mintFg,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
