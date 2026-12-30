import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

class MasterAdminDesktopTopBar extends StatelessWidget {
  final String eyebrow;
  final String subtitle;
  final NavigationStore app;

  const MasterAdminDesktopTopBar({
    super.key,
    required this.eyebrow,
    required this.subtitle,
    required this.app,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(220),
        border: Border(bottom: BorderSide(color: AppTheme.ink.withAlpha(8))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: app.goLanding,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.creamDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.ink.withAlpha(10)),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.home_rounded,
                size: 18,
                color: AppTheme.ink,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.periwinkleDark,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const NotificationBell(),
        ],
      ),
    );
  }
}

class MasterAdminMobileAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final NavigationStore app;
  final bool helpActive;
  final VoidCallback onOpenHelp;

  const MasterAdminMobileAppBar({
    super.key,
    required this.title,
    required this.app,
    required this.helpActive,
    required this.onOpenHelp,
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
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          Text(
            'GreenField Institute · Master Admin',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Support Center',
          onPressed: onOpenHelp,
          style: helpActive
              ? IconButton.styleFrom(backgroundColor: AppTheme.lavender)
              : null,
          icon: Icon(
            helpActive ? Icons.help_rounded : Icons.help_outline_rounded,
            color: helpActive ? AppTheme.periwinkleDark : AppTheme.ink,
            size: 21,
          ),
        ),
        const NotificationBell(),
        const SizedBox(width: 8),
      ],
    );
  }
}
