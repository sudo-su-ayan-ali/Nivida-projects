import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

class MasterAdminDesktopTopBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final NavigationStore app;

  const MasterAdminDesktopTopBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.app,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cream,
        border: Border(bottom: BorderSide(color: AppTheme.ink.withAlpha(8))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: app.goLanding,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.ink.withAlpha(15)),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 18,
                color: AppTheme.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                    letterSpacing: -0.02,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const NotificationBell(),
          const SizedBox(width: 8),
          RoleSwitcher(active: app.activeRole, onChanged: app.setRole),
        ],
      ),
    );
  }
}

class MasterAdminMobileAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final NavigationStore app;

  const MasterAdminMobileAppBar({
    super.key,
    required this.title,
    required this.app,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppTheme.cream,
      elevation: 0,
      leading: Builder(
        builder: (ctx) => IconButton(
          icon: const Icon(Icons.menu_rounded, color: AppTheme.ink),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppTheme.ink,
        ),
      ),
      actions: [
        const NotificationBell(),
        const SizedBox(width: 8),
        RoleSwitcher(active: app.activeRole, onChanged: app.setRole),
        const SizedBox(width: 12),
      ],
    );
  }
}