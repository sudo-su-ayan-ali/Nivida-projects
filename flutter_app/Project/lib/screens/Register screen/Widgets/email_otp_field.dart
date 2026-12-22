
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/screens/Register screen/otp_verificaion/otp_verification.dart';

class EmailOtpField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSubmit;
  final bool isLoading;
  final VoidCallback onClose;

  const EmailOtpField({
    super.key,
    required this.controller,
    required this.onSubmit,
    required this.onClose,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter your email',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'We will send you a one-time verification code.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.go,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter your email address';
            }

            final emailRegex = RegExp(
              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
            );

            if (!emailRegex.hasMatch(value.trim())) {
              return 'Please enter a valid email address';
            }

            return null;
          },
          //onFieldSubmitted: (_) => onSubmit(),
          decoration: InputDecoration(
            hintText: 'example123@gmail.com',
            hintStyle: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppTheme.muted,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppTheme.ink.withAlpha(20),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppTheme.ink.withAlpha(20),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AppTheme.periwinkleDark,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Colors.redAccent,
              ),
            ),
            suffixIcon: Padding(
              padding: const EdgeInsets.all(5),
              child: IconButton(
                onPressed: isLoading ? null :()=>openOtpPage(context,""),
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.navy,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: isLoading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                        
                      )
                    : const Icon(
                        Icons.arrow_forward_rounded,
                        size: 20,
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }

   void openOtpPage(BuildContext context, String email) {
  final cleanEmail = email.trim().toLowerCase();
  if (cleanEmail.isEmpty) return;

  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (routeContext) => Scaffold(
        backgroundColor: AppTheme.cream,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: OtpVerificationView(
              email: cleanEmail,
              onBack: () => Navigator.of(routeContext).pop(),
              onClose: () {
                Navigator.of(routeContext).pop();
                onClose;
              },
              onChangeEmail: () => Navigator.of(routeContext).pop(),
              onResendOtp: () => _sendOtp(cleanEmail),
              onVerifyOtp: (otpCode) async {
                // await _handleVerifyOtp(email: cleanEmail, otpCode: otpCode);
                // if (routeContext.mounted) {
                //   Navigator.of(routeContext).pop();
                // }
              },
            ),
          ),
        ),
      ),
    ),
  );
}

 


   Future<void> _sendOtp(String email) async {
  final trimmedEmail = email.trim().toLowerCase();
  if (trimmedEmail.isEmpty) {
    throw Exception('Please enter your email address.');
  }

  // `shouldCreateUser: true` sends a 6-digit email OTP for both new and existing users
  // (configured in Supabase Dashboard -> Authentication -> Email Templates -> Magic Link / OTP).
  // await Supabase.instance.client.auth.signInWithOtp(
  //   email: trimmedEmail,
  //   shouldCreateUser: true,
  // );
}

Future<void> _handleVerifyOtp(String email,String otpCode) async {
  // final trimmedEmail = _activeEmail.trim().toLowerCase();
  // final trimmedToken = otpCode.trim();

  // if (trimmedEmail.isEmpty) {
  //   throw Exception('Email address is missing. Please go back and re-enter it.');
  // }
  // if (trimmedToken.length < 6) {
  //   throw Exception('Please enter the 6-digit verification code.');
  // }

  // final AuthResponse response = await Supabase.instance.client.auth.verifyOTP(
  //   type: OtpType.email,
  //   email: trimmedEmail,
  //   token: trimmedToken,
  // );

  // if (response.session == null) {
  //   throw Exception('Verification succeeded, but no active session was returned.');
  // }

  // if (!mounted) return;
  // _completeAuth();
}
}
