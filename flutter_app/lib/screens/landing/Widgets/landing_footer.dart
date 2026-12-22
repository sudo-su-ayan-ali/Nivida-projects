import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class LandingFooter extends StatelessWidget {
  final bool isDesktop;

  const LandingFooter({
    super.key,
    required this.isDesktop,
  });

  static const List<String> _footerLinks = [
    'About',
    'Courses',
    'Partner Portal',
    'Privacy',
    'Terms',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : 24,
        vertical: isDesktop ? 28 : 24,
      ),
      decoration: const BoxDecoration(color: AppTheme.navy),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: _buildFooterBrand()),
                const SizedBox(width: 60),
                Expanded(flex: 2, child: _buildFooterNavigation()),
              ],
            )
          else ...[
            _buildFooterBrand(),
            const SizedBox(height: 24),
            _buildFooterNavigation(),
          ],
          const SizedBox(height: 24),
          Divider(color: Colors.white.withAlpha(18), height: 1),
          const SizedBox(height: 16),
          if (isDesktop)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '© 2026 ShikshaHub. All rights reserved.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: Colors.white.withAlpha(100),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Built for learning, without limits.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: Colors.white.withAlpha(80),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '© 2026 Vr Learners. All rights reserved.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: Colors.white.withAlpha(100),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Built for learning, without limits.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: Colors.white.withAlpha(80),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildFooterBrand() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.periwinkle.withAlpha(30),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.auto_awesome,
                color: AppTheme.periwinkle,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Vr Learners',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Text(
            'Multi-tenant educational platform delivering structured learning through live workshops, interactive animation-based modules, and tests.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: Colors.white.withAlpha(140),
              height: 1.55,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooterNavigation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Explore',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Colors.white.withAlpha(210),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 18,
          runSpacing: 10,
          children: _footerLinks.map(_footerLink).toList(),
        ),
      ],
    );
  }

  Widget _footerLink(String label) {
    return Text(
      label,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        color: Colors.white.withAlpha(180),
        fontWeight: FontWeight.w500,
      ),
    );
  }
}