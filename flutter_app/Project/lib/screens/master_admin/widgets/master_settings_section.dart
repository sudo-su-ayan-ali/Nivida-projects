import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/theme/app_theme.dart';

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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
    TextInputType? keyboardType,
  }) {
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
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppTheme.ink,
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
              _settingField('Organization Name', _orgNameController),
              const SizedBox(height: 12),
              _settingField(
                'Owner Email',
                _emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              _settingField(
                'Phone',
                _phoneController,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              Text(
                'Plan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                value: _selectedPlan,
                isExpanded: true,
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
                (v) {
                  setState(() => _emailNotifications = v);
                  _persistSettings();
                  _showSnack(
                    'Email Notifications ${v ? 'enabled' : 'disabled'}.',
                  );
                },
              ),
              Divider(color: AppTheme.ink.withAlpha(8)),
              _toggleRow(
                'SMS Alerts',
                _smsAlerts,
                (v) {
                  setState(() => _smsAlerts = v);
                  _persistSettings();
                  _showSnack('SMS Alerts ${v ? 'enabled' : 'disabled'}.');
                },
              ),
              Divider(color: AppTheme.ink.withAlpha(8)),
              _toggleRow(
                'Bhashini AI Translation',
                _bhashiniTranslation,
                (v) {
                  setState(() => _bhashiniTranslation = v);
                  _persistSettings();
                  _showSnack(
                    'Bhashini AI Translation ${v ? 'enabled' : 'disabled'}.',
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
