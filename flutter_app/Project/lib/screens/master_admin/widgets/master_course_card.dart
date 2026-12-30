import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';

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
      return 'lib/images/DSA.jpg';
    }
    if (title.contains('chemistry') || category.contains('chemistry')) {
      return 'lib/images/chemistryo.jpg';
    }
    if (title.contains('ui') && title.contains('ux')) {
      return 'lib/images/UI,UX.jpeg';
    }
    if (title.contains('physics') || category.contains('physics')) {
      return 'lib/images/physics.jpg';
    }
    return null;
  }

  Widget _buildImageHeader(Color catBg, Color catFg) {
    final path = _resolveAssetPath();
    final base = path == null
        ? Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.navy, Color(0xFF1E1B4B)],
              ),
            ),
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              course.emoji,
              style: const TextStyle(fontSize: 42),
            ),
          )
        : Image.asset(
            path,
            fit: BoxFit.cover,
            cacheWidth: 640,
            errorBuilder: (context, error, stackTrace) => Container(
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
            ),
          );

    return Stack(
      fit: StackFit.expand,
      children: [
        base,
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withAlpha(65),
                  Colors.transparent,
                  Colors.black.withAlpha(90),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: catBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    course.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: catFg,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(140),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    course.type.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metaItem(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.creamDark,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: AppTheme.inkSoft),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                color: AppTheme.inkSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (catBg, catFg) = AppTheme.categoryColors(course.category);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.ink.withAlpha(10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            height: 142,
            child: _buildImageHeader(catBg, catFg),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15.5,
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
                    fontSize: 11.5,
                    color: AppTheme.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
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
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.ink,
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton(
                      onPressed: onManage ?? () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.navy,
                        side: BorderSide(color: AppTheme.ink.withAlpha(22)),
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(11),
                        ),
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
