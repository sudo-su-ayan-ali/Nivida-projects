import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'master_admin_components.dart';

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

  bool get _compact => isCollapsed && !isMobile;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _compact ? 14 : 18,
            vertical: 18,
          ),
          child: Row(
            mainAxisAlignment:
                _compact ? MainAxisAlignment.center : MainAxisAlignment.start,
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
                  Icons.business_rounded,
                  color: AppTheme.periwinkle,
                  size: 20,
                ),
              ),
              if (!_compact) ...[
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
                        'MASTER ADMIN',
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
                    onTap: () => onToggleCollapse(true),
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
        if (!_compact)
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
                          'GF',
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
                          'GreenField Institute',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Enterprise Plan',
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
          padding: EdgeInsets.symmetric(horizontal: _compact ? 10 : 12),
          child: Column(
            children: [
              for (final section in MasterAdminSection.values)
                _buildNavItem(context, section),
            ],
          ),
        ),
        const Spacer(),
        if (_compact)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Center(
              child: InkWell(
                onTap: () => onToggleCollapse(false),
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
          padding: EdgeInsets.all(_compact ? 12 : 16),
          child: InkWell(
            onTap: onLogout,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: _compact ? 0 : 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent.withAlpha(45)),
              ),
              child: Row(
                mainAxisAlignment: _compact
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  if (!_compact) ...[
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
      width: isCollapsed ? 76 : 256,
      color: AppTheme.navy,
      child: SafeArea(right: false, child: content),
    );
  }

  Widget _buildNavItem(BuildContext context, MasterAdminSection section) {
    final active = activeSection == section;
    final badgeText = switch (section) {
      MasterAdminSection.courses => '${courses.length}',
      MasterAdminSection.coordinators => '${coordinators.length}',
      _ => null,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          onSelectSection(section);
          if (isMobile) Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.only(bottom: 5),
          padding: EdgeInsets.symmetric(
            horizontal: _compact ? 0 : 13,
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
            mainAxisAlignment:
                _compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(
                active ? section.activeIcon : section.icon,
                size: 19,
                color: active
                    ? AppTheme.periwinkle
                    : Colors.white.withAlpha(135),
              ),
              if (!_compact) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.label,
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
                      color: AppTheme.periwinkle.withAlpha(active ? 55 : 32),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.periwinkle,
                      ),
                    ),
                  )
                else if (active)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppTheme.periwinkle,
                      shape: BoxShape.circle,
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
