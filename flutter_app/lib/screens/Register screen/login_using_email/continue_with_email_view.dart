import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';
import '../otp_verificaion/widgets/auth_security_badge.dart';
import '../otp_verificaion/widgets/auth_sheet_header.dart';
import 'widgets/email_alternative_actions.dart';
import 'widgets/email_password_form_card.dart';

class ContinueWithEmailView extends StatefulWidget {
  final String initialEmail;
  final VoidCallback onBack;
  final VoidCallback onClose;
  final Future<void> Function(String email, String password) onSignInWithPassword;
  final Future<void> Function(String email) onSendOtpInstead;
  final ValueChanged<String>? onForgotPassword;

  const ContinueWithEmailView({
    super.key,
    this.initialEmail = '',
    required this.onBack,
    required this.onClose,
    required this.onSignInWithPassword,
    required this.onSendOtpInstead,
    this.onForgotPassword,
  });

  @override
  State<ContinueWithEmailView> createState() => _ContinueWithEmailViewState();
}

class _ContinueWithEmailViewState extends State<ContinueWithEmailView> {
  late final TextEditingController _emailController;
  final TextEditingController _passwordController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
  }

  Future<void> _submitPasswordSignIn() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (!_isValidEmail(email)) {
      setState(() => _errorText = 'Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorText = 'Password must be at least 6 characters.');
      return;
    }

    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });

    try {
      await widget.onSignInWithPassword(email, password);
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorText = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _handleSendOtpInstead() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      setState(
        () => _errorText = 'Enter your email address first to receive a code.',
      );
      return;
    }

    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });

    try {
      await widget.onSendOtpInstead(email);
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorText = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AuthSheetHeader(
          onBack: widget.onBack,
          onClose: widget.onClose,
        ),
        const SizedBox(height: 24),
        Text(
          'Continue with Email',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Sign in with your email and password or get a magic link',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13.5,
            color: AppTheme.inkSoft,
          ),
        ),
        const SizedBox(height: 22),
        EmailPasswordFormCard(
          emailController: _emailController,
          passwordController: _passwordController,
          isSubmitting: _isSubmitting,
          errorText: _errorText,
          onSubmit: _submitPasswordSignIn,
          onForgotPassword: () =>
              widget.onForgotPassword?.call(_emailController.text.trim()),
        ),
        EmailAlternativeActions(
          disabled: _isSubmitting,
          onSendOtpInstead: _handleSendOtpInstead,
        ),
        const SizedBox(height: 22),
        const AuthSecurityBadge(),
      ],
    );
  }
}