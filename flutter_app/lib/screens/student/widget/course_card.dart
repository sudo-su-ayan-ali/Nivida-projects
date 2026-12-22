
import 'package:flutter/material.dart';
import 'package:shikshahub/theme/app_theme.dart';

class CourseCard extends StatelessWidget {
  final String category;
  final String description;
  final IconData icon;

  const CourseCard({
    super.key,
    required this.category,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final categoryColors = AppTheme.categoryColors(category);

    return SizedBox(
      width: 250,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: categoryColors.$1,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: categoryColors.$2,
                ),
              ),
              const Spacer(),
              Text(
                category,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.inkSoft,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Start Learning →',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.periwinkleDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
