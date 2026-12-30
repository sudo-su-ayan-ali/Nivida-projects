import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/shared_widgets.dart';
import 'super_admin_components.dart';

class AdminTopBar extends StatelessWidget {
  final String eyebrow;
  final String subtitle;
  final int pendingApprovals;
  final VoidCallback onHome;

  const AdminTopBar({
    super.key,
    required this.eyebrow,
    required this.subtitle,
    required this.pendingApprovals,
    required this.onHome,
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
            onTap: onHome,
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
          if (pendingApprovals > 0) ...[
            const SizedBox(width: 10),
            SuperPillBadge(
              label: '$pendingApprovals pending',
              color: AppTheme.amberFg,
              icon: Icons.hourglass_top_rounded,
            ),
          ],
          const SizedBox(width: 10),
          const NotificationBell(),
        ],
      ),
    );
  }
}

class SuperAdminMobileAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;

  const SuperAdminMobileAppBar({
    super.key,
    required this.title,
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
            'Platform Owner · Super Admin',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
      actions: const [
        NotificationBell(),
        SizedBox(width: 8),
      ],
    );
  }
}
