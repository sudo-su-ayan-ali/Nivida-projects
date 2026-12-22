
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/screens/Register%20screen/Widgets/email_otp_field.dart';
import 'package:shikshahub/screens/Register%20screen/otp_verificaion/otp_verification.dart';
import 'package:shikshahub/theme/app_theme.dart';

class LoginSocialButtons extends StatelessWidget {
  final VoidCallback onGooglePressed;
  final VoidCallback onEmailPressed;
  final bool isLoading;
  final VoidCallback onClose;

  const LoginSocialButtons({
    super.key,
    required this.onGooglePressed,
    required this.onEmailPressed,
    required this.isLoading,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Divider(
                color: AppTheme.ink.withAlpha(25),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                'OR',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.muted,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            Expanded(
              child: Divider(
                color: AppTheme.ink.withAlpha(25),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: ()=>(),
                icon: const Icon(
                  Icons.g_mobiledata_rounded,
                  size: 25,
                ),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Continue with Google'),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.ink,
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                    horizontal: 8,
                  ),
                  side: BorderSide(
                    color: AppTheme.ink.withAlpha(25),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed:isLoading ? null:(){
                  onEmailPressed;
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    vertical: 15,
                    horizontal: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Continue with Email'),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    
    
  }

 
}
