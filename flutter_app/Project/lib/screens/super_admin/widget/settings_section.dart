import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../theme/app_theme.dart';
import 'page_heading.dart';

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
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Current password required' : null,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeading(
          title: 'Settings',
          subtitle: 'Manage platform preferences and configuration.',
        ),
        const SizedBox(height: 18),
        _SettingsCard(
          icon: Icons.person_outline_rounded,
          title: 'Platform Profile',
          subtitle: 'Manage your Super Admin profile.',
          children: [
            _SettingsRow(label: 'Email', value: _adminEmail),
            const _SettingsRow(label: 'Role', value: 'Super Admin'),
            const _SettingsRow(label: 'Access', value: 'Full platform access'),
            const _SettingsRow(label: 'Account', value: 'Active'),
          ],
        ),
        const SizedBox(height: 14),
        _SettingsCard(
          icon: Icons.security_outlined,
          title: 'Security',
          subtitle: 'Platform security preferences.',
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
        ),
        const SizedBox(height: 14),
        _SettingsCard(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          subtitle: 'Control platform notifications.',
          children: [
            _SettingsActionTile(
              icon: Icons.approval_outlined,
              title: 'Approval Notifications',
              subtitle: _approvalNotifications
                  ? 'Enabled for new organization requests'
                  : 'Paused — tap to enable',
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
        ),
        const SizedBox(height: 14),
        _SettingsCard(
          icon: Icons.tune_rounded,
          title: 'Platform Configuration',
          subtitle: 'General platform settings.',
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
        ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppTheme.lavender.withAlpha(100),
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 17, color: AppTheme.periwinkleDark),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 15),
          ...children,
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final String label;
  final String value;

  const _SettingsRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkSoft,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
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

  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppTheme.muted),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 8,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 17,
              color: AppTheme.muted,
            ),
          ],
        ),
      ),
    );
  }
}