import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class _SubjectNavItem {
  final String title;
  final IconData icon;
  final Color bg;
  final Color fg;

  const _SubjectNavItem({
    required this.title,
    required this.icon,
    required this.bg,
    required this.fg,
  });
}

class CoursesNavDropdown extends StatefulWidget {
  final ValueChanged<String>? onSelectCategory;
  final ValueChanged<String>? onSelectPopularCourse;

  const CoursesNavDropdown({
    super.key,
    this.onSelectCategory,
    this.onSelectPopularCourse,
  });

  @override
  State<CoursesNavDropdown> createState() => _CoursesNavDropdownState();
}

class _CoursesNavDropdownState extends State<CoursesNavDropdown> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _closeTimer;
  bool _isHovered = false;

  static const List<_SubjectNavItem> _courses = [
    _SubjectNavItem(
      title: 'Physics',
      icon: Icons.science_outlined,
      bg: AppTheme.skyBg,
      fg: AppTheme.skyFg,
    ),
    _SubjectNavItem(
      title: 'Chemistry',
      icon: Icons.biotech_outlined,
      bg: AppTheme.mintBg,
      fg: AppTheme.mintFg,
    ),
    _SubjectNavItem(
      title: 'Mathematics',
      icon: Icons.functions_rounded,
      bg: AppTheme.amberBg,
      fg: AppTheme.amberFg,
    ),
    _SubjectNavItem(
      title: 'Biology',
      icon: Icons.eco_outlined,
      bg: AppTheme.iceBg,
      fg: AppTheme.iceFg,
    ),
    _SubjectNavItem(
      title: 'Social Science',
      icon: Icons.public_outlined,
      bg: AppTheme.pinkBg,
      fg: AppTheme.pinkFg,
    ),
    _SubjectNavItem(
      title: 'Computer Science',
      icon: Icons.code_rounded,
      bg: AppTheme.violetBg,
      fg: AppTheme.violetFg,
    ),
    _SubjectNavItem(
      title: 'Economics',
      icon: Icons.trending_up_rounded,
      bg: AppTheme.yellowBg,
      fg: AppTheme.yellowFg,
    ),
  ];

  static const List<String> _popularCourses = [
    'DSA',
    'Class 11 Physics',
    'Class 11 Chemistry',
    'UI / UX',
  ];

  void _showDropdown() {
    _cancelCloseTimer();
    if (_overlayEntry != null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Positioned(
          width: 520,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            offset: const Offset(-180, 48),
            child: MouseRegion(
              onEnter: (_) => _cancelCloseTimer(),
              onExit: (_) => _scheduleClose(),
              child: _buildDropdown(),
            ),
          ),
        );
      },
    );

    Overlay.of(context).insert(_overlayEntry!);
    if (mounted) {
      setState(() => _isHovered = true);
    }
  }

  void _scheduleClose() {
    _cancelCloseTimer();
    _closeTimer = Timer(const Duration(milliseconds: 180), _hideDropdown);
  }

  void _cancelCloseTimer() {
    _closeTimer?.cancel();
    _closeTimer = null;
  }

  void _hideDropdown() {
    _cancelCloseTimer();
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) {
      setState(() => _isHovered = false);
    }
  }

  Widget _buildDropdown() {
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.ink.withAlpha(12)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(18),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Subjects',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.muted,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _courses
                        .map((course) => _courseDropdownItem(course))
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Container(
              width: 1,
              height: 150,
              color: AppTheme.ink.withAlpha(10),
            ),
            const SizedBox(width: 18),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Popular Right Now',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.muted,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._popularCourses.map(_popularCourseItem),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _courseDropdownItem(_SubjectNavItem course) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          _hideDropdown();
          widget.onSelectCategory?.call(course.title);
        },
        child: Container(
          width: 145,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: course.bg.withAlpha(90),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(course.icon, size: 17, color: course.fg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  course.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: course.fg.withAlpha(150),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _popularCourseItem(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: () {
            _hideDropdown();
            widget.onSelectPopularCourse?.call(title);
          },
          child: Row(
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppTheme.periwinkleDark,
                  shape: BoxShape.circle,
                ),
                child: SizedBox(width: 6, height: 6),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkSoft,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: AppTheme.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cancelCloseTimer();
    _overlayEntry?.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _showDropdown(),
        onExit: (_) => _scheduleClose(),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Courses',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: _isHovered ? FontWeight.w700 : FontWeight.w500,
                color: _isHovered ? AppTheme.periwinkleDark : AppTheme.ink,
              ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: _isHovered ? 0.5 : 0,
              duration: const Duration(milliseconds: 180),
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _isHovered ? AppTheme.periwinkleDark : AppTheme.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}