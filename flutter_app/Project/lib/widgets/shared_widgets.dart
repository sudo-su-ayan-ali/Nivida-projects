import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/mock_data.dart';
import '../services/platform_features_repository.dart';
import '../services/realtime_sync_service.dart';
import '../theme/app_theme.dart';

/// Bhashini AI multi-language audio/text switcher shown in headers.
class BhashiniSwitcher extends StatefulWidget {
  final String activeCode;
  final ValueChanged<String> onChanged;
  final bool compact;
  const BhashiniSwitcher({
    super.key,
    required this.activeCode,
    required this.onChanged,
    this.compact = false,
  });

  @override
  State<BhashiniSwitcher> createState() => _BhashiniSwitcherState();
}

class _BhashiniSwitcherState extends State<BhashiniSwitcher> {
  void _openSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.ink.withAlpha(30),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Choose Language',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Powered by Bhashini AI',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 400),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                itemCount: bhashiniLanguages.length,
                separatorBuilder: (_, __) => Divider(color: AppTheme.ink.withAlpha(8)),
                itemBuilder: (ctx, i) {
                  final lang = bhashiniLanguages[i];
                  final active = lang.code == widget.activeCode;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    leading: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: active ? AppTheme.coral.withAlpha(20) : AppTheme.creamDark,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        lang.code.toUpperCase(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: active ? AppTheme.coral : AppTheme.inkSoft,
                        ),
                      ),
                    ),
                    title: Text(
                      lang.label,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ink,
                      ),
                    ),
                    subtitle: Text(
                      lang.native,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppTheme.muted,
                      ),
                    ),
                    trailing: active
                        ? const Icon(Icons.check_circle, color: AppTheme.coral, size: 22)
                        : null,
                    onTap: () {
                      widget.onChanged(lang.code);
                      Navigator.pop(ctx);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = bhashiniLanguages.firstWhere((l) => l.code == widget.activeCode);
    if (widget.compact) {
      return InkWell(
        onTap: _openSheet,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.ink.withAlpha(15)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language, size: 16, color: AppTheme.coral),
              const SizedBox(width: 6),
              Text(
                lang.code.toUpperCase(),
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppTheme.muted),
            ],
          ),
        ),
      );
    }
    return InkWell(
      onTap: _openSheet,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.ink.withAlpha(15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: AppTheme.coral.withAlpha(15),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.record_voice_over, size: 16, color: AppTheme.coral),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Bhashini',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
                Text(
                  lang.native,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 6),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}

/// Pill that shows the current role and lets the user switch (demo navigation).
class RoleSwitcher extends StatefulWidget {
  final RoleKey active;
  final ValueChanged<RoleKey> onChanged;
  const RoleSwitcher({super.key, required this.active, required this.onChanged});

  @override
  State<RoleSwitcher> createState() => _RoleSwitcherState();
}

class _RoleSwitcherState extends State<RoleSwitcher> {
  void _openSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.ink.withAlpha(30),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Switch Role',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Preview each role-specific dashboard',
              style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 20),
            ..._roleOptions.map((r) {
              final active = r.key == widget.active;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: active ? AppTheme.coral.withAlpha(20) : AppTheme.creamDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(r.icon, size: 22, color: active ? AppTheme.coral : AppTheme.inkSoft),
                ),
                title: Text(
                  r.label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.ink,
                  ),
                ),
                subtitle: Text(
                  r.desc,
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.muted),
                ),
                trailing: active
                    ? const Icon(Icons.check_circle, color: AppTheme.coral, size: 22)
                    : const Icon(Icons.chevron_right, color: AppTheme.muted),
                onTap: () {
                  widget.onChanged(r.key);
                  Navigator.pop(ctx);
                },
              );
            }),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _roleOptions.firstWhere((o) => o.key == widget.active);
    return InkWell(
      onTap: _openSheet,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.ink.withAlpha(15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(r.icon, size: 16, color: AppTheme.coral),
            const SizedBox(width: 6),
            Text(
              r.label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}

class _RoleOption {
  final RoleKey key;
  final String label;
  final String desc;
  final IconData icon;
  const _RoleOption(this.key, this.label, this.desc, this.icon);
}

final _roleOptions = <_RoleOption>[
  _RoleOption(RoleKey.student, 'Student', 'Enrolled courses, player, resources', Icons.school_rounded),
  _RoleOption(RoleKey.coordinator, 'Coordinator', 'Batches, tests, content upload', Icons.cast_for_education_rounded),
  _RoleOption(RoleKey.admin, 'Admin', 'Org operations, staff, batch control', Icons.admin_panel_settings_rounded),
  _RoleOption(RoleKey.masterAdmin, 'Master Admin', 'Org revenue, account creation', Icons.business_rounded),
  _RoleOption(RoleKey.superAdmin, 'Super Admin', 'Tenant approvals, platform metrics', Icons.shield_rounded),
];

/// Reusable stat tile used across admin dashboards.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String? delta;
  final IconData icon;
  final Color? iconBg;
  final Color? iconColor;
  final bool positive;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.delta,
    this.iconBg,
    this.iconColor,
    this.positive = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: (iconBg ?? AppTheme.coral).withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 20, color: iconColor ?? AppTheme.coral),
              ),
              if (delta != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (positive ? AppTheme.emerald : AppTheme.rose).withAlpha(15),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        size: 12,
                        color: positive ? AppTheme.emerald : AppTheme.rose,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        delta!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: positive ? AppTheme.emerald : AppTheme.rose,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
              height: 1,
              letterSpacing: -0.02,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppTheme.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Notification bell with unread badge.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  List<AppNotification> _items = List<AppNotification>.from(notifications);
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    _loadLiveNotifications();
  }

  Future<void> _loadLiveNotifications() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;
      final rows = await PlatformFeaturesRepository().fetchNotifications(user.id);
      if (rows.isNotEmpty && mounted) {
        setState(() {
          _items = rows
              .map(
                (r) => AppNotification(
                  id: r['id'].toString(),
                  title: (r['title'] as String?) ?? 'Notification',
                  body: (r['body'] as String?) ?? '',
                  time: (r['created_at'] as String?)?.split('T').first ?? '',
                  type: 'info',
                  read: (r['is_read'] as bool?) ?? false,
                ),
              )
              .toList();
        });
      }
    } catch (_) {
      // Offline / unauthenticated fallback keeps mock notifications.
    }
  }

  @override
  Widget build(BuildContext context) {
    RealtimeSyncService? realtime;
    try {
      realtime = context.watch<RealtimeSyncService?>();
    } catch (_) {}
    if (realtime != null && realtime.revision != _lastSyncedRevision) {
      _lastSyncedRevision = realtime.revision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadLiveNotifications();
      });
    }
    final unread = _items.where((n) => !n.read).length;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => _openSheet(context),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.ink.withAlpha(15)),
        ),
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.notifications_none_rounded, size: 20, color: AppTheme.ink),
            if (unread > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppTheme.coral,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.ink.withAlpha(30),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Notifications',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 500),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _items.length,
                separatorBuilder: (_, __) => Divider(color: AppTheme.ink.withAlpha(8), height: 1),
                itemBuilder: (ctx, i) {
                  final n = _items[i];
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _items[i] = AppNotification(
                          id: n.id,
                          title: n.title,
                          body: n.body,
                          time: n.time,
                          type: n.type,
                          read: true,
                        );
                      });
                      PlatformFeaturesRepository()
                          .markNotificationRead(n.id)
                          .catchError((_) {});
                    },
                    child: _NotificationTile(notification: n),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotification notification;
  const _NotificationTile({required this.notification});

  Color get _bg {
    switch (notification.type) {
      case 'success':
        return AppTheme.emerald;
      case 'warning':
        return AppTheme.amber;
      case 'course':
        return AppTheme.coral;
      default:
        return AppTheme.cyan;
    }
  }

  IconData get _icon {
    switch (notification.type) {
      case 'success':
        return Icons.check_circle_outline;
      case 'warning':
        return Icons.warning_amber_rounded;
      case 'course':
        return Icons.play_circle_outline;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _bg.withAlpha(15),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(_icon, size: 20, color: _bg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        notification.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                    ),
                    if (!notification.read)
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppTheme.coral,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  notification.body,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.inkSoft,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notification.time,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar circle with initials.
class InitialsAvatar extends StatelessWidget {
  final String initials;
  final double size;
  final Color? bg;
  final Color? fg;
  const InitialsAvatar({super.key, required this.initials, this.size = 40, this.bg, this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg ?? AppTheme.coral.withAlpha(20),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: GoogleFonts.plusJakartaSans(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: fg ?? AppTheme.coral,
        ),
      ),
    );
  }
}

/// Linear progress bar with label.
class ProgressMeter extends StatelessWidget {
  final int value;
  final Color? color;
  final double height;
  const ProgressMeter({super.key, required this.value, this.color, this.height = 6});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: value / 100,
        minHeight: height,
        backgroundColor: AppTheme.ink.withAlpha(10),
        valueColor: AlwaysStoppedAnimation<Color>(color ?? AppTheme.coral),
      ),
    );
  }
}
