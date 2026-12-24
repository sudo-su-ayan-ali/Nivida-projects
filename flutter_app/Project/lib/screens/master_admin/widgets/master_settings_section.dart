import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class MasterSettingsSection extends StatefulWidget {
  const MasterSettingsSection({super.key});

  @override
  State<MasterSettingsSection> createState() => _MasterSettingsSectionState();
}

class _MasterSettingsSectionState extends State<MasterSettingsSection> {
  bool _emailNotifications = true;
  bool _smsAlerts = false;
  bool _bhashiniTranslation = true;

  Widget _settingField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          decoration: InputDecoration(
            hintText: value,
            hintStyle: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: AppTheme.ink,
            ),
          ),
        ),
      ],
    );
  }

  Widget _toggleRow(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.ink,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppTheme.periwinkleDark,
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
        Text(
          'Settings',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Organization settings and preferences',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.ink.withAlpha(8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Organization Profile',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 16),
              _settingField('Organization Name', 'GreenField Institute'),
              const SizedBox(height: 12),
              _settingField('Owner Email', 'principal@greenfield.edu'),
              const SizedBox(height: 12),
              _settingField('Phone', '+91 91100 44556'),
              const SizedBox(height: 12),
              _settingField('Plan', 'Enterprise'),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Organization settings saved.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.save_outlined, size: 16),
                label: const Text('Save Changes'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.ink.withAlpha(8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Preferences',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 16),
              _toggleRow(
                'Email Notifications',
                _emailNotifications,
                (v) => setState(() => _emailNotifications = v),
              ),
              Divider(color: AppTheme.ink.withAlpha(8)),
              _toggleRow(
                'SMS Alerts',
                _smsAlerts,
                (v) => setState(() => _smsAlerts = v),
              ),
              Divider(color: AppTheme.ink.withAlpha(8)),
              _toggleRow(
                'Bhashini AI Translation',
                _bhashiniTranslation,
                (v) => setState(() => _bhashiniTranslation = v),
              ),
            ],
          ),
        ),
      ],
    );
  }
}