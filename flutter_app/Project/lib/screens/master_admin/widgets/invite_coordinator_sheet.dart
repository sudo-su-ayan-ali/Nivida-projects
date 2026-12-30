import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/screens/Register%20screen/Widgets/password_strength_checker.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/utils/browser_open.dart';
import 'package:shikshahub/widgets/responsive.dart';

/// Builds a Gmail compose URL with a pre-filled invitation email draft.
String buildCoordinatorInviteGmailUrl({
  required String fullName,
  required String email,
  required String phone,
  required String role,
  required String salary,
}) {
  final effectiveRole = role.trim().isEmpty ? 'Coordinator' : role.trim();
  final subject = 'Invitation to Join VRLearners as $effectiveRole';

  final buffer = StringBuffer()
    ..writeln('Dear $fullName,')
    ..writeln()
    ..writeln(
      'You are invited to join our organization on VRLearners as a $effectiveRole.',
    )
    ..writeln()
    ..writeln('Invitation Details:')
    ..writeln('- Role: $effectiveRole')
    ..writeln('- Email: $email');

  if (phone.trim().isNotEmpty) {
    buffer.writeln('- Phone: ${phone.trim()}');
  }
  if (salary.trim().isNotEmpty) {
    buffer.writeln('- Compensation: ₹${salary.trim()}');
  }

  buffer
    ..writeln()
    ..writeln(
      'Please reply to this email or follow the onboarding link from our team to complete your account setup.',
    )
    ..writeln()
    ..writeln('Best regards,')
    ..write('Master Admin Team');

  return Uri.https('mail.google.com', '/mail/', {
    'view': 'cm',
    'fs': '1',
    'to': email.trim(),
    'su': subject,
    'body': buffer.toString(),
  }).toString();
}

void showInviteCoordinatorModal(
  BuildContext context, {
  required VoidCallback onSent,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _InviteCoordinatorSheet(onSent: onSent),
  );
}

class _InviteCoordinatorSheet extends StatefulWidget {
  final VoidCallback onSent;

  const _InviteCoordinatorSheet({required this.onSent});

  @override
  State<_InviteCoordinatorSheet> createState() =>
      _InviteCoordinatorSheetState();
}

class _InviteCoordinatorSheetState extends State<_InviteCoordinatorSheet> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _roleController = TextEditingController(text: 'Coordinator');
  final _salaryController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _openGmailDraft = false;
  bool _submitting = false;
  String? _errorText;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _roleController.dispose();
    _salaryController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateCoordinator() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (name.isEmpty) {
      setState(() => _errorText = 'Please enter the coordinator\'s full name.');
      return;
    }
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _errorText = 'Please enter a valid email address.');
      return;
    }
    if (!PasswordStrengthChecker.isStrong(password)) {
      setState(
        () => _errorText =
            'Password must satisfy all strength requirements below.',
      );
      return;
    }
    if (password != confirmPassword) {
      setState(() => _errorText = 'Passwords do not match.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
    final salaryVal =
        int.tryParse(_salaryController.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
            75000;
    final created = Coordinator(
      id: 'co-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      email: email,
      phone: _phoneController.text.trim(),
      avatar: initials,
      coursesCount: 0,
      studentsCount: 0,
      revenueFromCourses: 0,
      status: 'Active',
      payoutStatus: 'Pending',
      salaryAmount: salaryVal,
      leavesTaken: 0,
      leavesTotal: 12,
      courseNames: const [],
      joinedOn: DateTime.now().toIso8601String().split('T').first,
    );

    final res = await PersistenceRepository().createCoordinatorAccount(
      coordinator: created,
      password: password,
      designation: _roleController.text.trim().isEmpty
          ? 'Coordinator'
          : _roleController.text.trim(),
    );
    if (!mounted) return;
    if (!res.ok) {
      setState(() {
        _submitting = false;
        _errorText = res.message;
      });
      return;
    }

    if (!coordinators.any((c) => c.email.toLowerCase() == email)) {
      coordinators.insert(0, created);
    }

    if (_openGmailDraft) {
      final gmailUrl = buildCoordinatorInviteGmailUrl(
        fullName: name,
        email: email,
        phone: _phoneController.text,
        role: _roleController.text,
        salary: _salaryController.text,
      );
      openUrlInNewTab(gmailUrl);
    }

    Navigator.pop(context);
    widget.onSent();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppBreakpoints.formMax),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppTheme.ink.withAlpha(30),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppTheme.periwinkle.withAlpha(20),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: AppTheme.periwinkleDark,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Add Coordinator & Login',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.ink,
                                ),
                              ),
                              Text(
                                'Creates a secure Supabase Auth teacher login (no plaintext stored)',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _InviteField(
                      label: 'Full Name',
                      hint: 'e.g., Dr. Priya Menon',
                      controller: _nameController,
                    ),
                    const SizedBox(height: 12),
                    _InviteField(
                      label: 'Email Address',
                      hint: 'priya@greenfield.edu',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    _InviteField(
                      label: 'Phone Number',
                      hint: '+91 98765 43210',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _InviteField(
                            label: 'Role',
                            hint: 'Coordinator',
                            controller: _roleController,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _InviteField(
                            label: 'Salary (₹)',
                            hint: '75,000',
                            controller: _salaryController,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _InviteField(
                      label: 'Login Password',
                      hint: 'Set strong initial password',
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      onChanged: (_) => setState(() {}),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _InviteField(
                      label: 'Confirm Password',
                      hint: 'Re-enter login password',
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirm,
                      onChanged: (_) => setState(() {}),
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscureConfirm = !_obscureConfirm,
                        ),
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    PasswordStrengthChecker(password: _passwordController.text),
                    const SizedBox(height: 8),
                    Material(
                      color: Colors.transparent,
                      child: CheckboxListTile(
                        value: _openGmailDraft,
                        onChanged: (v) =>
                            setState(() => _openGmailDraft = v ?? false),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          'Also open Gmail welcome draft (password is never included)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.inkSoft,
                          ),
                        ),
                      ),
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorText!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed:
                            _submitting ? null : _handleCreateCoordinator,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.navy,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.person_add_alt_1_rounded, size: 16),
                        label: Text(
                          _submitting
                              ? 'Creating Login...'
                              : 'Create Coordinator Login',
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InviteField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final bool obscureText;
  final ValueChanged<String>? onChanged;
  final Widget? suffixIcon;

  const _InviteField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
    this.obscureText = false,
    this.onChanged,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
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
          obscureText: obscureText,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffixIcon,
            hintStyle: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: AppTheme.muted.withAlpha(160),
            ),
          ),
        ),
      ],
    );
  }
}
