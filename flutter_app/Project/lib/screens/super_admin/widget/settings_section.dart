import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import 'page_heading.dart';

class SettingsSection extends StatelessWidget {
  final void Function(String message, Color color) onShowMessage;

  const SettingsSection({
    super.key,
    required this.onShowMessage,
  });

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
          children: const [
            _SettingsRow(label: 'Role', value: 'Super Admin'),
            _SettingsRow(label: 'Access', value: 'Full platform access'),
            _SettingsRow(label: 'Account', value: 'Active'),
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
              onTap: () => onShowMessage(
                'Change Password will be available soon',
                AppTheme.ink,
              ),
            ),
            _SettingsActionTile(
              icon: Icons.verified_user_outlined,
              title: 'Two-factor Authentication',
              subtitle: 'Add an additional layer of security',
              onTap: () => onShowMessage(
                'Two-factor Authentication will be available soon',
                AppTheme.ink,
              ),
            ),
            _SettingsActionTile(
              icon: Icons.devices_outlined,
              title: 'Active Sessions',
              subtitle: 'Review signed-in devices',
              onTap: () => onShowMessage(
                'Active Sessions will be available soon',
                AppTheme.ink,
              ),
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
              subtitle: 'Notifications for new organization requests',
              onTap: () => onShowMessage(
                'Approval Notifications will be available soon',
                AppTheme.ink,
              ),
            ),
            _SettingsActionTile(
              icon: Icons.email_outlined,
              title: 'Email Notifications',
              subtitle: 'Manage platform email alerts',
              onTap: () => onShowMessage(
                'Email Notifications will be available soon',
                AppTheme.ink,
              ),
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
              subtitle: 'Default platform language',
              onTap: () => onShowMessage(
                'Language will be available soon',
                AppTheme.ink,
              ),
            ),
            _SettingsActionTile(
              icon: Icons.currency_rupee_rounded,
              title: 'Currency',
              subtitle: 'Platform revenue currency',
              onTap: () => onShowMessage(
                'Currency will be available soon',
                AppTheme.ink,
              ),
            ),
            _SettingsActionTile(
              icon: Icons.storage_outlined,
              title: 'Data Management',
              subtitle: 'Platform data and storage settings',
              onTap: () => onShowMessage(
                'Data Management will be available soon',
                AppTheme.ink,
              ),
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