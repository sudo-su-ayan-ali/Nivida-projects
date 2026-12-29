import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class PasswordStrengthChecker extends StatelessWidget {
  final String password;

  const PasswordStrengthChecker({super.key, required this.password});

  static bool hasMinLength(String p) => p.length >= 8;
  static bool hasUppercase(String p) => RegExp(r'[A-Z]').hasMatch(p);
  static bool hasLowercase(String p) => RegExp(r'[a-z]').hasMatch(p);
  static bool hasNumber(String p) => RegExp(r'[0-9]').hasMatch(p);
  static bool hasSpecialChar(String p) =>
      RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-+=\[\]\\/~`]').hasMatch(p);

  static int score(String p) {
    var count = 0;
    if (hasMinLength(p)) count++;
    if (hasUppercase(p)) count++;
    if (hasLowercase(p)) count++;
    if (hasNumber(p)) count++;
    if (hasSpecialChar(p)) count++;
    return count;
  }

  static bool isStrong(String p) => score(p) == 5;

  @override
  Widget build(BuildContext context) {
    final passed = score(password);
    final progress = passed / 5.0;
    final (label, color) = switch (passed) {
      <= 1 => ('Weak', AppTheme.rose),
      2 || 3 => ('Fair', AppTheme.amber),
      4 => ('Good', AppTheme.periwinkleDark),
      _ => ('Strong', AppTheme.emerald),
    };

    final rules = [
      ('At least 8 characters', hasMinLength(password)),
      ('One uppercase letter (A-Z)', hasUppercase(password)),
      ('One lowercase letter (a-z)', hasLowercase(password)),
      ('One number (0-9)', hasNumber(password)),
      ('One special character (!@#\$%^&*)', hasSpecialChar(password)),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.ink.withAlpha(15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Password Strength',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.inkSoft,
                ),
              ),
              const Spacer(),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppTheme.ink.withAlpha(15),
              color: color,
            ),
          ),
          const SizedBox(height: 10),
          ...rules.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(
                    r.$2
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 14,
                    color: r.$2 ? AppTheme.emerald : AppTheme.muted,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.$1,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: r.$2 ? FontWeight.w600 : FontWeight.w500,
                        color: r.$2 ? AppTheme.ink : AppTheme.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
