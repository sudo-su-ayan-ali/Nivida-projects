import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'widgets/auth_security_badge.dart';
import 'widgets/auth_sheet_header.dart';
import 'widgets/otp_banner_card.dart';
import 'widgets/otp_digit_keypad_row.dart';

class OtpVerificationView extends StatefulWidget {
  final String email;
  final VoidCallback onBack;
  final VoidCallback onClose;
  final VoidCallback onChangeEmail;
  final Future<void> Function(String otpCode) onVerifyOtp;
  final Future<void> Function() onResendOtp;

  const OtpVerificationView({
    super.key,
    required this.email,
    required this.onBack,
    required this.onClose,
    required this.onChangeEmail,
    required this.onVerifyOtp,
    required this.onResendOtp,
  });

  @override
  State<OtpVerificationView> createState() => _OtpVerificationViewState();
}

class _OtpVerificationViewState extends State<OtpVerificationView> {
  final GlobalKey<OtpDigitKeypadRowState> _keypadKey =
      GlobalKey<OtpDigitKeypadRowState>();
  String _code = '';
  bool _isVerifying = false;
  String? _errorText;
  int _secondsRemaining = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String get _formattedCountdown {
    final mins = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final secs = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _submitVerification([String? codeOverride]) async {
    final target = codeOverride ?? _code;
    if (target.length < 6) {
      setState(() => _errorText = 'Please enter all 6 digits.');
      return;
    }

    setState(() {
      _errorText = null;
      _isVerifying = true;
    });

    try {
      await widget.onVerifyOtp(target);
    } catch (e) {
      if (mounted) {
        setState(
          () => _errorText = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0 || _isVerifying) return;
    setState(() => _errorText = null);
    _keypadKey.currentState?.clearDigits();
    await widget.onResendOtp();
    _startCountdown();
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
        const SizedBox(height: 20),
        OtpBannerCard(email: widget.email),
        const SizedBox(height: 22),
        Text(
          'Enter 6-digit code',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 12),
        OtpDigitKeypadRow(
          key: _keypadKey,
          onChanged: (value) => setState(() => _code = value),
          onCompleted: (value) => _submitVerification(value),
        ),
        if (_errorText != null) ...[
          const SizedBox(height: 10),
          Text(
            _errorText!,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.coralFg,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: _secondsRemaining == 0 ? _handleResend : null,
            child: Text(
              _secondsRemaining > 0
                  ? 'Resend code in $_formattedCountdown'
                  : 'Resend code',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _secondsRemaining > 0
                    ? AppTheme.periwinkleDark
                    : AppTheme.navy,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed:
                (_isVerifying || _code.length < 6) ? null : _submitVerification,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.navy,
              disabledBackgroundColor: AppTheme.navy.withAlpha(110),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: _isVerifying
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    'Verify & Continue',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _isVerifying ? null : widget.onChangeEmail,
            child: Text(
              'Change email address',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.inkSoft,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const AuthSecurityBadge(),
      ],
    );
  }
}