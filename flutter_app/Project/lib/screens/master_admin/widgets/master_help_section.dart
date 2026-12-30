import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/theme/app_theme.dart';

class MasterHelpSection extends StatelessWidget {
  const MasterHelpSection({super.key});

  static const List<(String, String)> _faqs = [
    (
      'How do I invite a coordinator?',
      'Go to the Coordinators section and click "Invite Coordinator". Enter their details and set a strong password to provision their login immediately.',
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

  void _showTip(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.navy,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Widget _helpCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required String tip,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: AppTheme.ink.withAlpha(9)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showTip(context, tip),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withAlpha(20),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 21, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: AppTheme.muted,
              ),
            ],
          ),
        ),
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
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Find answers, walkthrough tips, and organization support resources',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth >= 700 ? 3 : 1;
            const spacing = 12.0;
            final width =
                (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: width,
                  child: _helpCard(
                    context: context,
                    icon: Icons.menu_book_rounded,
                    title: 'Documentation',
                    subtitle: 'Read the full guide',
                    color: AppTheme.periwinkleDark,
                    tip: 'Browse the FAQs below for setup and billing guides.',
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _helpCard(
                    context: context,
                    icon: Icons.play_circle_outline_rounded,
                    title: 'Video Tutorials',
                    subtitle: 'Watch how-to videos',
                    color: AppTheme.emerald,
                    tip: 'Walkthrough clips are available in your onboarding kit.',
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _helpCard(
                    context: context,
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Contact Support',
                    subtitle: 'Chat with our team',
                    color: AppTheme.amberFg,
                    tip: 'Enterprise support replies within 1 business hour.',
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
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: AppTheme.ink.withAlpha(9)),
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
                const SizedBox(height: 12),
                for (final faq in _faqs)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    shape: const Border(),
                    collapsedShape: Border(
                      bottom: BorderSide(color: AppTheme.ink.withAlpha(7)),
                    ),
                    title: Text(
                      faq.$1,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            faq.$2,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              color: AppTheme.inkSoft,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
