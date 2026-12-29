import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class LandingFooter extends StatelessWidget {
  final bool isDesktop;
  final VoidCallback? onBrowseCourses;
  final VoidCallback? onSelectLiveWorkshops;
  final VoidCallback? onSelectPartner;

  const LandingFooter({
    super.key,
    required this.isDesktop,
    this.onBrowseCourses,
    this.onSelectLiveWorkshops,
    this.onSelectPartner,
  });

  void _showLegalDialog(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(
            body,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              color: AppTheme.inkSoft,
              height: 1.55,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : 24,
        vertical: isDesktop ? 36 : 28,
      ),
      decoration: const BoxDecoration(color: AppTheme.navy),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _buildFooterBrand()),
                    const SizedBox(width: 48),
                    Expanded(flex: 2, child: _buildExploreColumn(context)),
                    const SizedBox(width: 32),
                    Expanded(flex: 2, child: _buildSupportColumn(context)),
                  ],
                )
              else ...[
                _buildFooterBrand(),
                const SizedBox(height: 24),
                _buildExploreColumn(context),
                const SizedBox(height: 20),
                _buildSupportColumn(context),
              ],
              const SizedBox(height: 28),
              Divider(color: Colors.white.withAlpha(18), height: 1),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    '© 2026 VRLearners. All rights reserved.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: Colors.white.withAlpha(140),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Built for interactive learning, without limits.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: Colors.white.withAlpha(110),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
              'VRLearners',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Text(
            'Multi-tenant educational platform delivering structured learning through live workshops, interactive animation-based modules, and AI-assisted checkpoints.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: Colors.white.withAlpha(160),
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExploreColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Explore',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        _footerLink('Courses', onTap: onBrowseCourses),
        _footerLink('Live Workshops', onTap: onSelectLiveWorkshops),
        _footerLink('Partner Portal', onTap: onSelectPartner),
        _footerLink(
          'About VRLearners',
          onTap: () => _showLegalDialog(
            context,
            'About VRLearners',
            'VRLearners empowers schools, colleges, and coaching institutes with interactive animation-based learning, checkpoints, live workshops, and multi-tenant analytics.',
          ),
        ),
      ],
    );
  }

  Widget _buildSupportColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Support & Legal',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        _footerLink(
          'Privacy Policy',
          onTap: () => _showLegalDialog(
            context,
            'Privacy Policy',
            'VRLearners enforces strict multi-tenant data isolation via PostgreSQL Row Level Security (RLS) and encrypted credential storage.',
          ),
        ),
        _footerLink(
          'Terms of Service',
          onTap: () => _showLegalDialog(
            context,
            'Terms of Service',
            'Access to organization dashboards and courses is governed by role-based access control and institution agreements.',
          ),
        ),
        _footerLink(
          'Contact Support',
          onTap: () => _showLegalDialog(
            context,
            'Contact Support',
            'Reach our platform team at support@vrlearners.edu for onboarding, billing, or technical assistance.',
          ),
        ),
      ],
    );
  }

  Widget _footerLink(String label, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: Colors.white.withAlpha(185),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
