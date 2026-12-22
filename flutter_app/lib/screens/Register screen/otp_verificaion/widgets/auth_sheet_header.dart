import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class AuthSheetHeader extends StatelessWidget {
  final VoidCallback? onBack;
  final VoidCallback onClose;

  const AuthSheetHeader({
    super.key,
    this.onBack,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (onBack != null)
          _HeaderCircleButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back',
            onTap: onBack!,
          )
        else
          const SizedBox(width: 40, height: 40),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.navy,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.school_rounded,
                  color: AppTheme.periwinkle,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'VR Learners',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                  letterSpacing: -0.02,
                ),
              ),
            ],
          ),
        ),
        _HeaderCircleButton(
          icon: Icons.close_rounded,
          tooltip: 'Close',
          onTap: onClose,
        ),
      ],
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.ink.withAlpha(15)),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: AppTheme.ink),
        ),
      ),
    );
  }
}