
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class LoginSecureFooter extends StatelessWidget {
  const LoginSecureFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.verified_user_rounded,
          size: 19,
          color: AppTheme.mintFg,
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '100% SAFE & SECURE',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'We never post without your permission.',
                textAlign: TextAlign.left,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
