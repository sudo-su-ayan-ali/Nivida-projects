import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

class MasterCourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback? onManage;

  const MasterCourseCard({
    super.key,
    required this.course,
    this.onManage,
  });

  String? _resolveAssetPath() {
    final title = course.title.toLowerCase();
    final category = course.category.toLowerCase();

    if (title.contains('dsa') || title.contains('data structure')) {
      return 'assets/images/courses/DSA.jpg';
    }
    if (title.contains('chemistry') || category.contains('chemistry')) {
      return 'assets/images/courses/chemistryo.jpg';
    }
    if (title.contains('ui') && title.contains('ux')) {
      return 'assets/images/courses/UI,UX.jpeg';
    }
    if (title.contains('physics') || category.contains('physics')) {
      return 'assets/images/courses/physics.jpg';
    }
    return null;
  }

  Widget _buildImageHeader() {
    final path = _resolveAssetPath();
    if (path == null) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.periwinkle, AppTheme.lavender],
          ),
        ),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Text(
          course.category,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: AppTheme.navy,
          ),
        ),
      );
    }

    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: AppTheme.creamDark,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Text(
            course.category,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: AppTheme.inkSoft,
            ),
          ),
        );
      },
    );
  }

  Widget _metaItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppTheme.muted),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 10,
            color: AppTheme.muted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final (catBg, catFg) = AppTheme.categoryColors(course.category);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            height: 145,
            child: _buildImageHeader(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: catBg,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        course.category,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: catFg,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      course.type.label,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  course.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  course.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppTheme.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _metaItem(Icons.person_outline_rounded, course.instructor),
                    _metaItem(
                      Icons.menu_book_outlined,
                      '${course.lessons} lessons',
                    ),
                    _metaItem(
                      Icons.people_outline_rounded,
                      '${formatCompact(course.students)} students',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: AppTheme.ink.withAlpha(8), height: 1),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      formatINR(course.price),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.ink,
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: onManage ?? () {},
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                      ),
                      child: const Text('Manage'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}