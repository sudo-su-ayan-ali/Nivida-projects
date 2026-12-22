
import 'package:flutter/material.dart';

import 'package:shikshahub/screens/student/widget/section_title.dart';
import 'package:shikshahub/screens/student/widget/course_card.dart';

class RecommendedCoursesSection extends StatelessWidget {
  const RecommendedCoursesSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(
          title: 'Recommended Courses',
          subtitle: 'Courses selected for you',
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 220,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: const [
              CourseCard(
                category: 'Physics',
                description: 'Build strong concepts',
                icon: Icons.science,
              ),
              SizedBox(width: 16),
              CourseCard(
                category: 'Chemistry',
                description: 'Learn through concepts',
                icon: Icons.biotech,
              ),
              SizedBox(width: 16),
              CourseCard(
                category: 'Mathematics',
                description: 'Master problem solving',
                icon: Icons.calculate,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
