import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class EmailAlternativeActions extends StatelessWidget {
  final bool disabled;
  final VoidCallback onSendOtpInstead;

  const EmailAlternativeActions({
    super.key,
    required this.disabled,
    required this.onSendOtpInstead,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Divider(color: AppTheme.ink.withAlpha(14))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'OR',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.muted,
                  letterSpacing: 0.08,
                ),
              ),
            ),
            Expanded(child: Divider(color: AppTheme.ink.withAlpha(14))),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton(
            onPressed: disabled ? null : onSendOtpInstead,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppTheme.creamDark.withAlpha(140),
              foregroundColor: AppTheme.ink,
              side: BorderSide(color: AppTheme.ink.withAlpha(18)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: Text(
              'Send One-Time Code Instead',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}