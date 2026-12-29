import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class MasterHelpSection extends StatelessWidget {
  const MasterHelpSection({super.key});

  static const List<(String, String)> _faqs = [
    (
      'How do I invite a coordinator?',
      'Go to the Coordinators section and click "Invite Coordinator". Enter their email and they will receive an invitation to join your organization.',
    ),
    (
      'How are coordinator payouts calculated?',
      'Payouts are based on the salary amount set for each coordinator. You can process payouts manually from the coordinator\'s detail card.',
    ),
    (
      'Can I track student progress across courses?',
      'Yes, each course card shows student count and the coordinator table shows total students per coordinator.',
    ),
    (
      'How does Bhashini AI translation work?',
      'Bhashini provides real-time translation of course content into 10 Indian languages. It can be toggled in Settings > Preferences.',
    ),
  ];

  Widget _helpCard(IconData icon, String title, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withAlpha(15),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Help & Support',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Find answers and get support',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 600 ? 3 : 1;
            const spacing = 14.0;
            final width =
                (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: width,
                  child: _helpCard(
                    Icons.menu_book_rounded,
                    'Documentation',
                    'Read the full guide',
                    AppTheme.periwinkleDark,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _helpCard(
                    Icons.play_circle_outline_rounded,
                    'Video Tutorials',
                    'Watch how-to videos',
                    AppTheme.emerald,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _helpCard(
                    Icons.chat_bubble_outline_rounded,
                    'Contact Support',
                    'Chat with our team',
                    AppTheme.amber,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppTheme.ink.withAlpha(8)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Frequently Asked Questions',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 16),
                ..._faqs.map(
                  (faq) => ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      faq.$1,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.ink,
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          faq.$2,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: AppTheme.inkSoft,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}