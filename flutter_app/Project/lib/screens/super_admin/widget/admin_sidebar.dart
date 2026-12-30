import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../data/mock_data.dart';
import '../../../theme/app_theme.dart';

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String title;

  const _NavItemData({
    required this.icon,
    required this.activeIcon,
    required this.title,
  });
}

class AdminSidebar extends StatelessWidget {
  final String activeSection;
  final bool expanded;
  final bool isMobile;
  final ValueChanged<String> onSelectSection;
  final VoidCallback onLogout;
  final VoidCallback onToggleExpand;

  static const double _expandedWidth = 256;
  static const double _collapsedWidth = 76;

  static const List<_NavItemData> _mainItems = [
    _NavItemData(
      icon: Icons.space_dashboard_outlined,
      activeIcon: Icons.space_dashboard_rounded,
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
  ];

  const AdminSidebar({
    super.key,
    required this.activeSection,
    required this.expanded,
    required this.onSelectSection,
    required this.onLogout,
    required this.onToggleExpand,
    this.isMobile = false,
  });

  bool get _showLabels => expanded || isMobile;

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        tenants.where((t) => t.status == TenantStatus.pending).length;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _showLabels ? 18 : 14,
            vertical: 18,
          ),
          child: Row(
            mainAxisAlignment:
                _showLabels ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.periwinkle.withAlpha(65),
                      AppTheme.periwinkle.withAlpha(25),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.shield_rounded,
                  color: AppTheme.periwinkle,
                  size: 20,
                ),
              ),
              if (_showLabels) ...[
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ShikshaHub',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'SUPER ADMIN',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.periwinkle.withAlpha(210),
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isMobile)
                  InkWell(
                    onTap: onToggleExpand,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: Colors.white.withAlpha(140),
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (_showLabels)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withAlpha(14)),
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppTheme.periwinkle.withAlpha(45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'SA',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: AppTheme.emerald,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.navy, width: 1.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Platform Owner',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Full Access Console',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            color: Colors.white.withAlpha(135),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Divider(color: Colors.white.withAlpha(12), height: 1),
        const SizedBox(height: 14),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: _showLabels ? 12 : 10),
          child: Column(
            children: [
              for (final item in _mainItems)
                _buildNavTile(
                  context,
                  item,
                  badgeText: switch (item.title) {
                    'Master Admins' => '${tenants.length}',
                    'Approvals' => pendingCount > 0 ? '$pendingCount' : null,
                    _ => null,
                  },
                  badgeColor: item.title == 'Approvals'
                      ? AppTheme.amber
                      : AppTheme.periwinkle,
                ),
              const SizedBox(height: 8),
              Divider(color: Colors.white.withAlpha(12), height: 1),
              const SizedBox(height: 8),
              for (final item in _footerItems) _buildNavTile(context, item),
            ],
          ),
        ),
        const Spacer(),
        if (!_showLabels)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Center(
              child: InkWell(
                onTap: onToggleExpand,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.all(_showLabels ? 16 : 12),
          child: InkWell(
            onTap: onLogout,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: _showLabels ? 14 : 0,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent.withAlpha(45)),
              ),
              child: Row(
                mainAxisAlignment: _showLabels
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  if (_showLabels) ...[
                    const SizedBox(width: 11),
                    Text(
                      'Logout',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );

    if (isMobile) {
      return Drawer(
        backgroundColor: AppTheme.navy,
        child: SafeArea(child: content),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: expanded ? _expandedWidth : _collapsedWidth,
      color: AppTheme.navy,
      child: SafeArea(right: false, child: content),
    );
  }

  Widget _buildNavTile(
    BuildContext context,
    _NavItemData item, {
    String? badgeText,
    Color badgeColor = AppTheme.periwinkle,
  }) {
    final active = activeSection == item.title;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          onSelectSection(item.title);
          if (isMobile) Navigator.pop(context);
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 5),
          padding: EdgeInsets.symmetric(
            horizontal: _showLabels ? 13 : 0,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: active
                ? AppTheme.periwinkle.withAlpha(32)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: active
                ? Border.all(color: AppTheme.periwinkle.withAlpha(55))
                : null,
          ),
          child: Row(
            mainAxisAlignment: _showLabels
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              Icon(
                active ? item.activeIcon : item.icon,
                size: 19,
                color: active
                    ? AppTheme.periwinkle
                    : Colors.white.withAlpha(135),
              ),
              if (_showLabels) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active
                          ? Colors.white
                          : Colors.white.withAlpha(175),
                    ),
                  ),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withAlpha(active ? 55 : 32),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
