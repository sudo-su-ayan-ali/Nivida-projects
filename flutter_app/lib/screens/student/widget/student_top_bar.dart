
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class StudentTopBar extends StatelessWidget {
  final String title;

  const StudentTopBar({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cream,
        border: Border(
          bottom: BorderSide(
            color: AppTheme.ink.withAlpha(8),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
          ),

          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none_rounded,
            ),
            color: AppTheme.inkSoft,
          ),

          const SizedBox(width: 4),

          const CircleAvatar(
            radius: 19,
            backgroundColor: AppTheme.lavender,
            child: Icon(
              Icons.person_rounded,
              color: AppTheme.periwinkleDark,
            ),
          ),
        ],
      ),
    );
  }
}
