import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/screens/master_admin/master_admin_screen .dart';

class _SidebarEntry {
  final IconData icon;
  final String label;
  final MasterAdminSection section;

  const _SidebarEntry({
    required this.icon,
    required this.label,
    required this.section,
  });
}

class MasterAdminSidebar extends StatelessWidget {
  final MasterAdminSection activeSection;
  final bool isCollapsed;
  final bool isMobile;
  final ValueChanged<MasterAdminSection> onSelectSection;
  final ValueChanged<bool> onToggleCollapse;
  final VoidCallback onLogout;

  const MasterAdminSidebar({
    super.key,
    required this.activeSection,
    required this.isCollapsed,
    required this.isMobile,
    required this.onSelectSection,
    required this.onToggleCollapse,
    required this.onLogout,
  });

  static const List<_SidebarEntry> _items = [
    _SidebarEntry(
      icon: Icons.dashboard_rounded,
      label: 'Dashboard',
      section: MasterAdminSection.dashboard,
    ),
    _SidebarEntry(
      icon: Icons.menu_book_rounded,
      label: 'Courses',
      section: MasterAdminSection.courses,
    ),
    _SidebarEntry(
      icon: Icons.people_alt_rounded,
      label: 'Coordinators',
      section: MasterAdminSection.coordinators,
    ),
    _SidebarEntry(
      icon: Icons.analytics_rounded,
      label: 'Analytics',
      section: MasterAdminSection.analytics,
    ),
    _SidebarEntry(
      icon: Icons.settings_rounded,
      label: 'Settings',
      section: MasterAdminSection.settings,
    ),
    _SidebarEntry(
      icon: Icons.help_outline_rounded,
      label: 'Help',
      section: MasterAdminSection.help,
    ),
  ];

  bool get _compactView => isCollapsed && !isMobile;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.periwinkle.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.business_rounded,
                  color: AppTheme.periwinkle,
                  size: 20,
                ),
              ),
              if (!_compactView) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Master Admin',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'GreenField Institute',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: Colors.white.withAlpha(120),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!isMobile && !isCollapsed)
                InkWell(
                  onTap: () => onToggleCollapse(true),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      color: Colors.white.withAlpha(120),
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Divider(color: Colors.white.withAlpha(10), height: 1),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: _items.map((item) {
              final active = activeSection == item.section;
              return GestureDetector(
                onTap: () {
                  onSelectSection(item.section);
                  if (isMobile) Navigator.pop(context);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: EdgeInsets.symmetric(
                    horizontal: _compactView ? 0 : 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? AppTheme.periwinkle.withAlpha(25)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: _compactView
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      Icon(
                        item.icon,
                        size: 18,
                        color: active
                            ? AppTheme.periwinkle
                            : Colors.white.withAlpha(120),
                      ),
                      if (!_compactView) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.label,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? Colors.white
                                  : Colors.white.withAlpha(160),
                            ),
                          ),
                        ),
                        if (active)
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppTheme.periwinkle,
                              shape: BoxShape.circle,
                            ),
                            child: SizedBox(width: 6, height: 6),
                          ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const Spacer(),
        if (_compactView)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 8),
            child: InkWell(
              onTap: () => onToggleCollapse(false),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(8),
                  borderRadius: BorderRadius.circular(8),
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
        Padding(
          padding: const EdgeInsets.all(16),
          child: InkWell(
            onTap: onLogout,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: _compactView ? 0 : 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: _compactView
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  if (!_compactView) ...[
                    const SizedBox(width: 12),
                    Text(
                      'Logout',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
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
      width: isCollapsed ? 72 : 260,
      color: AppTheme.navy,
      child: SafeArea(right: false, child: content),
    );
  }
}