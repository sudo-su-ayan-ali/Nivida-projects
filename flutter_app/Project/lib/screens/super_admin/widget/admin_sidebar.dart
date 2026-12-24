import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String title;
  final Color? color;
  final bool isLogout;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.title,
    this.color,
    this.isLogout = false,
  });
}

class AdminSidebar extends StatelessWidget {
  final String activeSection;
  final bool expanded;
  final ValueChanged<String> onSelectSection;
  final VoidCallback onLogout;
  final VoidCallback onToggleExpand;

  static const double _expandedWidth = 210;
  static const double _collapsedWidth = 72;

  static const List<_NavItemData> _mainItems = [
    _NavItemData(
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      title: 'Dashboard',
    ),
    _NavItemData(
      icon: Icons.admin_panel_settings_outlined,
      activeIcon: Icons.admin_panel_settings_rounded,
      title: 'Master Admins',
    ),
    _NavItemData(
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics_rounded,
      title: 'Analytics',
    ),
    _NavItemData(
      icon: Icons.fact_check_outlined,
      activeIcon: Icons.fact_check_rounded,
      title: 'Approvals',
    ),
  ];

  static const List<_NavItemData> _footerItems = [
    _NavItemData(
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
      title: 'Settings',
    ),
    _NavItemData(
      icon: Icons.logout_rounded,
      activeIcon: Icons.logout_rounded,
      title: 'Logout',
      color: AppTheme.rose,
      isLogout: true,
    ),
  ];

  const AdminSidebar({
    super.key,
    required this.activeSection,
    required this.expanded,
    required this.onSelectSection,
    required this.onLogout,
    required this.onToggleExpand,
  });

  @override
  Widget build(BuildContext context) {
    final width = expanded ? _expandedWidth : _collapsedWidth;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: width,
      decoration: BoxDecoration(
        color: AppTheme.navy,
        border: Border(
          right: BorderSide(color: Colors.white.withAlpha(18)),
        ),
      ),
      child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 20),
          if (expanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'PLATFORM',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withAlpha(120),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            )
          else
            const SizedBox(height: 4),
          const SizedBox(height: 8),
          ..._mainItems.map(_buildNavTile),
          const Spacer(),
          if (expanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Divider(color: Colors.white.withAlpha(15), height: 1),
            ),
          const SizedBox(height: 10),
          ..._footerItems.map(_buildNavTile),
          const SizedBox(height: 12),
          _buildCollapseButton(),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        expanded ? 16 : 12,
        14,
        expanded ? 16 : 12,
        0,
      ),
      child: Row(
        mainAxisAlignment:
            expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.periwinkleDark,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 19,
            ),
          ),
          if (expanded) ...[
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'Nexlearn',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNavTile(_NavItemData item) {
    final active = activeSection == item.title;
    final itemColor =
        item.color ?? (active ? Colors.white : Colors.white.withAlpha(170));

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? 10 : 8,
        vertical: 2,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            if (item.isLogout) {
              onLogout();
            } else {
              onSelectSection(item.title);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 38,
            padding: EdgeInsets.symmetric(horizontal: expanded ? 10 : 0),
            decoration: BoxDecoration(
              color: active ? Colors.white.withAlpha(18) : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment:
                  expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Icon(
                  active ? item.activeIcon : item.icon,
                  size: 17,
                  color: itemColor,
                ),
                if (expanded) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: itemColor,
                      ),
                    ),
                  ),
                  if (active && !item.isLogout)
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppTheme.periwinkle,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox(width: 5, height: 5),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCollapseButton() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: expanded ? 14 : 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onToggleExpand,
        child: Container(
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(12),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: Colors.white.withAlpha(18)),
          ),
          child: Row(
            mainAxisAlignment:
                expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              const SizedBox(width: 8),
              Icon(
                expanded
                    ? Icons.keyboard_double_arrow_left_rounded
                    : Icons.keyboard_double_arrow_right_rounded,
                size: 17,
                color: Colors.white.withAlpha(170),
              ),
              if (expanded) ...[
                const SizedBox(width: 7),
                Text(
                  'Collapse',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withAlpha(170),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }
}