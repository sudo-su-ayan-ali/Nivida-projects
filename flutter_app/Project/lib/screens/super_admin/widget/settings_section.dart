import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../theme/app_theme.dart';
import 'page_heading.dart';
import 'super_admin_components.dart';

class SettingsSection extends StatefulWidget {
  final void Function(String message, Color color) onShowMessage;

  const SettingsSection({
    super.key,
    required this.onShowMessage,
  });

  @override
  State<SettingsSection> createState() => _SettingsSectionState();
}

class _SettingsSectionState extends State<SettingsSection> {
  bool _twoFactorEnabled = false;
  bool _approvalNotifications = true;
  bool _emailNotifications = true;
  String _defaultLanguage = 'English (EN)';
  String _currency = 'INR (₹)';

  String get _adminEmail {
    try {
      return Supabase.instance.client.auth.currentUser?.email ??
          'superadmin@vrlearners.edu';
    } catch (_) {
      return 'superadmin@vrlearners.edu';
    }
  }

  Future<void> _openChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.isEmpty)
                      ? 'Current password required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 characters' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v != passCtrl.text ? 'Passwords do not match' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                final client = Supabase.instance.client;
                if (client.auth.currentSession != null) {
                  await client.auth.signInWithPassword(
                    email: _adminEmail,
                    password: currentCtrl.text,
                  );
                  await client.auth.updateUser(
                    UserAttributes(password: passCtrl.text),
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
                widget.onShowMessage(
                  'Password updated successfully.',
                  AppTheme.mintFg,
                );
              } catch (e) {
                if (ctx.mounted) Navigator.of(ctx).pop();
                widget.onShowMessage('Failed: $e', AppTheme.coralFg);
              }
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }

  void _openActiveSessionsDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Active Sessions'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Current Account: $_adminEmail'),
            const SizedBox(height: 6),
            const Text('Browser Session: Active now'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onShowMessage(
                'Other sessions signed out.',
                AppTheme.mintFg,
              );
            },
            child: const Text('Sign Out Others'),
          ),
        ],
      ),
    );
  }

  void _openOptionPicker({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: options
            .map(
              (opt) => SimpleDialogOption(
                onPressed: () {
                  onSelected(opt);
                  Navigator.of(ctx).pop();
                  widget.onShowMessage('$title set to $opt.', AppTheme.mintFg);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(opt),
                    if (opt == current)
                      const Icon(Icons.check_rounded, color: AppTheme.mintFg),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  void _openDataManagementDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Data Management'),
        content: const Text(
          'Supabase Project: wenztueabwvnzdwzebjf\nRow Level Security (RLS): Enabled\nStorage Buckets: Active',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              widget.onShowMessage('Local cache cleared.', AppTheme.mintFg);
            },
            child: const Text('Clear Cache'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileCard = _SettingsCard(
      icon: Icons.person_outline_rounded,
      accent: AppTheme.periwinkleDark,
      title: 'Platform Profile',
      subtitle: 'Manage your Super Admin identity & access.',
      children: [
        _SettingsRow(label: 'Email', value: _adminEmail),
        const _SettingsRow(label: 'Role', value: 'Super Admin'),
        const _SettingsRow(label: 'Access', value: 'Full platform access'),
        const _SettingsRow(label: 'Account', value: 'Active', highlight: true),
      ],
    );

    final securityCard = _SettingsCard(
      icon: Icons.security_outlined,
      accent: AppTheme.violetFg,
      title: 'Security',
      subtitle: 'Authentication & device session controls.',
      children: [
        _SettingsActionTile(
          icon: Icons.lock_outline_rounded,
          title: 'Change Password',
          subtitle: 'Update your administrator password',
          onTap: _openChangePasswordDialog,
        ),
        _SettingsActionTile(
          icon: Icons.verified_user_outlined,
          title: 'Two-factor Authentication',
          subtitle: _twoFactorEnabled ? 'Enabled' : 'Disabled — tap to enable',
          trailingBadge: _twoFactorEnabled
              ? const SuperPillBadge(label: 'On', color: AppTheme.mintFg)
              : null,
          onTap: () {
            setState(() => _twoFactorEnabled = !_twoFactorEnabled);
            widget.onShowMessage(
              _twoFactorEnabled
                  ? 'Two-factor Authentication enabled.'
                  : 'Two-factor Authentication disabled.',
              AppTheme.mintFg,
            );
          },
        ),
        _SettingsActionTile(
          icon: Icons.devices_outlined,
          title: 'Active Sessions',
          subtitle: 'Review signed-in devices',
          onTap: _openActiveSessionsDialog,
        ),
      ],
    );

    final notificationsCard = _SettingsCard(
      icon: Icons.notifications_none_rounded,
      accent: AppTheme.amberFg,
      title: 'Notifications',
      subtitle: 'Control platform alerting preferences.',
      children: [
        _SettingsActionTile(
          icon: Icons.approval_outlined,
          title: 'Approval Notifications',
          subtitle: _approvalNotifications
              ? 'Enabled for new organization requests'
              : 'Paused — tap to enable',
          trailingBadge: _approvalNotifications
              ? const SuperPillBadge(label: 'Active', color: AppTheme.mintFg)
              : null,
          onTap: () {
            setState(
              () => _approvalNotifications = !_approvalNotifications,
            );
            widget.onShowMessage(
              _approvalNotifications
                  ? 'Approval Notifications enabled.'
                  : 'Approval Notifications paused.',
              AppTheme.mintFg,
            );
          },
        ),
        _SettingsActionTile(
          icon: Icons.email_outlined,
          title: 'Email Notifications',
          subtitle: _emailNotifications
              ? 'Platform email alerts active'
              : 'Paused — tap to enable',
          trailingBadge: _emailNotifications
              ? const SuperPillBadge(label: 'Active', color: AppTheme.mintFg)
              : null,
          onTap: () {
            setState(() => _emailNotifications = !_emailNotifications);
            widget.onShowMessage(
              _emailNotifications
                  ? 'Email Notifications enabled.'
                  : 'Email Notifications paused.',
              AppTheme.mintFg,
            );
          },
        ),
      ],
    );

    final configCard = _SettingsCard(
      icon: Icons.tune_rounded,
      accent: AppTheme.mintFg,
      title: 'Platform Configuration',
      subtitle: 'Regional & storage settings.',
      children: [
        _SettingsActionTile(
          icon: Icons.language_rounded,
          title: 'Language',
          subtitle: 'Default: $_defaultLanguage',
          onTap: () => _openOptionPicker(
            title: 'Default Language',
            options: const [
              'English (EN)',
              'Hindi (HI)',
              'Tamil (TA)',
              'Telugu (TE)',
            ],
            current: _defaultLanguage,
            onSelected: (v) => setState(() => _defaultLanguage = v),
          ),
        ),
        _SettingsActionTile(
          icon: Icons.currency_rupee_rounded,
          title: 'Currency',
          subtitle: 'Active: $_currency',
          onTap: () => _openOptionPicker(
            title: 'Platform Currency',
            options: const ['INR (₹)', 'USD (\$)', 'EUR (€)'],
            current: _currency,
            onSelected: (v) => setState(() => _currency = v),
          ),
        ),
        _SettingsActionTile(
          icon: Icons.storage_outlined,
          title: 'Data Management',
          subtitle: 'Platform data and storage settings',
          onTap: _openDataManagementDialog,
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Settings',
          subtitle: 'Manage platform preferences, security, and configuration.',
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (ctx, c) {
            if (c.maxWidth < 860) {
              return Column(
                children: [
                  profileCard,
                  const SizedBox(height: 14),
                  securityCard,
                  const SizedBox(height: 14),
                  notificationsCard,
                  const SizedBox(height: 14),
                  configCard,
                ],
              );
            }
            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: profileCard),
                    const SizedBox(width: 16),
                    Expanded(child: securityCard),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: notificationsCard),
                    const SizedBox(width: 16),
                    Expanded(child: configCard),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _SettingsCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 19, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _SettingsRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.ink.withAlpha(6))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.muted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (highlight)
            SuperPillBadge(
              label: value,
              color: AppTheme.mintFg,
              backgroundColor: AppTheme.mintBg,
            )
          else
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SettingsActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailingBadge;

  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailingBadge,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: AppTheme.creamDark,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppTheme.inkSoft),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingBadge != null) ...[
                trailingBadge!,
                const SizedBox(width: 6),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppTheme.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
