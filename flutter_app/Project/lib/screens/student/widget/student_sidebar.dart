
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class StudentSidebar extends StatelessWidget {
  final int selectedIndex;
  final bool isExpanded;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onToggle;

  const StudentSidebar({
    super.key,
    required this.selectedIndex,
    required this.isExpanded,
    required this.onDestinationSelected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: isExpanded ? 238 : 76,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(
            color: AppTheme.ink.withAlpha(10),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),

            const SizedBox(height: 8),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                ),
                children: [
                  _buildNavigationItem(
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    title: 'Home',
                    index: 0,
                  ),
                  _buildNavigationItem(
                    icon: Icons.menu_book_outlined,
                    selectedIcon: Icons.menu_book_rounded,
                    title: 'My Courses',
                    index: 1,
                  ),
                  _buildNavigationItem(
                    icon: Icons.explore_outlined,
                    selectedIcon: Icons.explore_rounded,
                    title: 'Explore Courses',
                    index: 2,
                  ),
                  _buildNavigationItem(
                    icon: Icons.assignment_outlined,
                    selectedIcon: Icons.assignment_rounded,
                    title: 'Assignments',
                    index: 3,
                  ),
                  _buildNavigationItem(
                    icon: Icons.bar_chart_outlined,
                    selectedIcon: Icons.bar_chart_rounded,
                    title: 'Progress',
                    index: 4,
                  ),
                  _buildNavigationItem(
                    icon: Icons.event_outlined,
                    selectedIcon: Icons.event_rounded,
                    title: 'Upcoming',
                    index: 5,
                  ),
                  _buildNavigationItem(
                    icon: Icons.video_camera_front_outlined,
                    selectedIcon:
                        Icons.video_camera_front_rounded,
                    title: 'Live Workshops',
                    index: 6,
                  ),
                ],
              ),
            ),

            // Settings stays above the profile.
            Padding(
              padding: EdgeInsets.fromLTRB(
                isExpanded ? 12 : 10,
                8,
                isExpanded ? 12 : 10,
                8,
              ),
              child: _buildNavigationItem(
                icon: Icons.settings_outlined,
                selectedIcon: Icons.settings_rounded,
                title: 'Settings',
                index: 7,
              ),
            ),

            _buildProfile(),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // HEADER
  // ------------------------------------------------------------

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isExpanded ? 18 : 10,
        vertical: 18,
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: isExpanded
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.school_rounded,
                  size: 38,
                  color: AppTheme.periwinkleDark,
                ),

                if (isExpanded) ...[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'ShikshaHub',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.navy,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(width: 6),

          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onToggle,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.cream,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isExpanded
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  size: 20,
                  color: AppTheme.inkSoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // NAVIGATION ITEM
  // ------------------------------------------------------------

  Widget _buildNavigationItem({
    required IconData icon,
    required IconData selectedIcon,
    required String title,
    required int index,
  }) {
    final bool selected = selectedIndex == index;

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Tooltip(
        message: isExpanded ? '' : title,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onDestinationSelected(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 46,
              padding: EdgeInsets.symmetric(
                horizontal: isExpanded ? 13 : 0,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.lavender.withAlpha(100)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: isExpanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? selectedIcon : icon,
                    size: 20,
                    color: selected
                        ? AppTheme.periwinkleDark
                        : AppTheme.inkSoft,
                  ),

                  if (isExpanded) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? AppTheme.ink
                              : AppTheme.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // STUDENT PROFILE
  // ------------------------------------------------------------

  Widget _buildProfile() {
    return Container(
      padding: EdgeInsets.all(isExpanded ? 14 : 10),
      decoration: BoxDecoration(
        color: AppTheme.cream,
        border: Border(
          top: BorderSide(
            color: AppTheme.ink.withAlpha(10),
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: isExpanded
            ? MainAxisAlignment.start
            : MainAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: AppTheme.lavender,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              'G',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.periwinkleDark,
              ),
            ),
          ),

          if (isExpanded) ...[
            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Student',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'View Profile',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      color: AppTheme.inkSoft,
                    ),
                  ),
                ],
              ),
            ),

            IconButton(
              tooltip: 'Profile options',
              onPressed: () {},
              icon: const Icon(
                Icons.more_horiz_rounded,
                size: 19,
              ),
              color: AppTheme.muted,
            ),
          ],
        ],
      ),
    );
  }
}
