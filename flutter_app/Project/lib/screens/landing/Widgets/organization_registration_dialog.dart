import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../theme/app_theme.dart';

class OrganizationRegistrationDialog extends StatefulWidget {
  const OrganizationRegistrationDialog({super.key});

  @override
  State<OrganizationRegistrationDialog> createState() =>
      _OrganizationRegistrationDialogState();
}

class _OrganizationRegistrationDialogState
    extends State<OrganizationRegistrationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _orgNameController = TextEditingController();
  final _orgEmailController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressController = TextEditingController();
  final _applicantNameController = TextEditingController();
  final _applicantEmailController = TextEditingController();
  final _reasonController = TextEditingController();

  String _orgType = 'School';
  String _designation = 'Principal';
  bool _submitting = false;
  String? _errorMessage;

  static const _orgTypes = [
    'School',
    'College',
    'Coaching Institute',
    'University',
    'Other',
  ];

  static const _designations = [
    'Principal',
    'Director',
    'Owner',
    'Other',
  ];

  @override
  void dispose() {
    _orgNameController.dispose();
    _orgEmailController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _applicantNameController.dispose();
    _applicantEmailController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      await Supabase.instance.client.from('organization_requests').insert({
        'organization_name': _orgNameController.text.trim(),
        'organization_type': _orgType,
        'organization_email': _orgEmailController.text.trim().toLowerCase(),
        'contact_number': _contactController.text.trim(),
        'address': _addressController.text.trim(),
        'applicant_name': _applicantNameController.text.trim(),
        'applicant_email': _applicantEmailController.text.trim().toLowerCase(),
        'designation': _designation,
        'reason': _reasonController.text.trim(),
        'status': 'pending',
      });

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      setState(() {
        _errorMessage = e.code == '23505'
            ? 'An active application already exists for this organization email.'
            : e.message;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to submit application: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Organization Registration',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Text(
                  'Submit your institution details for Super Admin review.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.inkSoft,
                  ),
                ),
                const SizedBox(height: 16),
                if (_errorMessage != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.coralBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.coralFg,
                      ),
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionLabel('Organization Information'),
                        const SizedBox(height: 8),
                        _field(_orgNameController, 'Organization Name'),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _orgType,
                          decoration: _inputDecoration('Organization Type'),
                          items: _orgTypes
                              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _orgType = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        _field(_orgEmailController, 'Official Email', isEmail: true),
                        const SizedBox(height: 10),
                        _field(_contactController, 'Contact Number'),
                        const SizedBox(height: 10),
                        _field(_addressController, 'Complete Address', maxLines: 2),
                        const SizedBox(height: 18),
                        _sectionLabel('Proposed Master Admin'),
                        const SizedBox(height: 8),
                        _field(_applicantNameController, 'Full Name'),
                        const SizedBox(height: 10),
                        _field(
                          _applicantEmailController,
                          'Applicant Email Address',
                          isEmail: true,
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _designation,
                          decoration: _inputDecoration('Designation'),
                          items: _designations
                              .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _designation = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        _field(_reasonController, 'Reason for Joining', maxLines: 3),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Submit Application'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String title) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppTheme.navy,
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool isEmail = false,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.text,
      decoration: _inputDecoration(label),
      validator: (value) {
        final v = value?.trim() ?? '';
        if (v.isEmpty) return '$label is required';
        if (isEmail && (!v.contains('@') || !v.contains('.'))) {
          return 'Enter a valid email address';
        }
        return null;
      },
    );
  }
}
