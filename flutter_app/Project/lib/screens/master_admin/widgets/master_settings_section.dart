import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'master_admin_components.dart';

class MasterSettingsSection extends StatefulWidget {
  const MasterSettingsSection({super.key});

  @override
  State<MasterSettingsSection> createState() => _MasterSettingsSectionState();
}

class _MasterSettingsSectionState extends State<MasterSettingsSection> {
  final _orgNameController = TextEditingController(text: 'GreenField Institute');
  final _emailController = TextEditingController(
    text: 'principal@greenfield.edu',
  );
  final _phoneController = TextEditingController(text: '+91 91100 44556');
  String _selectedPlan = 'Enterprise';
  String? _formError;

  bool _emailNotifications = true;
  bool _smsAlerts = false;
  bool _bhashiniTranslation = true;
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    _syncSettings();
  }

  Future<void> _syncSettings() async {
    final row = await PersistenceRepository().fetchTenantSettings();
    if (row == null || !mounted) return;
    setState(() {
      _orgNameController.text =
          (row['org_name'] ?? _orgNameController.text).toString();
      _emailController.text =
          (row['owner_email'] ?? _emailController.text).toString();
      _phoneController.text =
          (row['phone'] ?? _phoneController.text).toString();
      final p = (row['plan'] ?? _selectedPlan).toString();
      if (['Starter', 'Growth', 'Enterprise'].contains(p)) {
        _selectedPlan = p;
      }
      _emailNotifications = row['email_notifications'] == true;
      _smsAlerts = row['sms_alerts'] == true;
      _bhashiniTranslation = row['bhashini_translation'] == true;
    });
  }

  Future<void> _persistSettings() async {
    await PersistenceRepository().saveTenantSettings(
      orgName: _orgNameController.text.trim(),
      ownerEmail: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      plan: _selectedPlan,
      emailNotifications: _emailNotifications,
      smsAlerts: _smsAlerts,
      bhashiniTranslation: _bhashiniTranslation,
    );
  }

  @override
  void dispose() {
    _orgNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: isError ? Colors.red.shade700 : AppTheme.emerald,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }

  void _saveProfile() {
    final orgName = _orgNameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();

    if (orgName.isEmpty) {
      setState(() => _formError = 'Organization name cannot be empty.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _formError = 'Please enter a valid owner email.');
      return;
    }
    if (phone.isEmpty) {
      setState(() => _formError = 'Please enter a contact phone number.');
      return;
    }

    setState(() => _formError = null);
    _persistSettings();
    _showSnack('Saved settings for $orgName ($_selectedPlan plan).');
  }

  Widget _settingField(
    String label,
    TextEditingController controller, {
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.inkSoft,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.ink,
          ),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 18, color: AppTheme.muted),
            filled: true,
            fillColor: AppTheme.creamDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _toggleTile({
    required IconData icon,
    required Color color,
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.creamDark,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withAlpha(22),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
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
    RealtimeSyncService? realtime;
    try {
      realtime = context.watch<RealtimeSyncService?>();
    } catch (_) {}
    if (realtime != null && realtime.revision != _lastSyncedRevision) {
      _lastSyncedRevision = realtime.revision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncSettings();
      });
    }

    final profileCard = Container(
      padding: const EdgeInsets.all(22),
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.lavender,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.business_rounded,
                  color: AppTheme.navy,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Organization Profile',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      'Identity, owner contact & subscription tier',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _settingField(
            'Organization Name',
            _orgNameController,
            icon: Icons.school_outlined,
          ),
          const SizedBox(height: 12),
          _settingField(
            'Owner Email',
            _emailController,
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          _settingField(
            'Phone',
            _phoneController,
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          Text(
            'Plan',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.inkSoft,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _selectedPlan,
            isExpanded: true,
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.workspace_premium_outlined,
                size: 18,
                color: AppTheme.muted,
              ),
              filled: true,
              fillColor: AppTheme.creamDark,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            items: ['Starter', 'Growth', 'Enterprise']
                .map(
                  (plan) => DropdownMenuItem(
                    value: plan,
                    child: Text(plan),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedPlan = value);
              }
            },
          ),
          if (_formError != null) ...[
            const SizedBox(height: 12),
            Text(
              _formError!,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.red.shade700,
              ),
            ),
          ],
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _saveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.navy,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            icon: const Icon(Icons.save_outlined, size: 17),
            label: const Text('Save Changes'),
          ),
        ],
      ),
    );

    final preferencesCard = Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Preferences',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Notification delivery & AI language capabilities',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 16),
          _toggleTile(
            icon: Icons.mark_email_read_outlined,
            color: AppTheme.periwinkleDark,
            label: 'Email Notifications',
            subtitle: 'Enrollment alerts, payouts & staff updates',
            value: _emailNotifications,
            onChanged: (v) {
              setState(() => _emailNotifications = v);
              _persistSettings();
              _showSnack(
                'Email Notifications ${v ? 'enabled' : 'disabled'}.',
              );
            },
          ),
          _toggleTile(
            icon: Icons.sms_outlined,
            color: AppTheme.amberFg,
            label: 'SMS Alerts',
            subtitle: 'Urgent downtime and attendance notifications',
            value: _smsAlerts,
            onChanged: (v) {
              setState(() => _smsAlerts = v);
              _persistSettings();
              _showSnack('SMS Alerts ${v ? 'enabled' : 'disabled'}.');
            },
          ),
          _toggleTile(
            icon: Icons.translate_rounded,
            color: AppTheme.emerald,
            label: 'Bhashini AI Translation',
            subtitle: 'Translate lessons into 10 Indian languages',
            value: _bhashiniTranslation,
            onChanged: (v) {
              setState(() => _bhashiniTranslation = v);
              _persistSettings();
              _showSnack(
                'Bhashini AI Translation ${v ? 'enabled' : 'disabled'}.',
              );
            },
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Settings',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppTheme.ink,
                letterSpacing: -0.02,
              ),
            ),
            MasterPillBadge(
              label: '$_selectedPlan Tier',
              color: AppTheme.violetFg,
              icon: Icons.workspace_premium_rounded,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Organization profile, subscription plan, and notification preferences',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, c) {
            if (c.maxWidth < 860) {
              return Column(
                children: [
                  profileCard,
                  const SizedBox(height: 18),
                  preferencesCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: profileCard),
                const SizedBox(width: 18),
                Expanded(flex: 5, child: preferencesCard),
              ],
            );
          },
        ),
      ],
    );
  }
}
