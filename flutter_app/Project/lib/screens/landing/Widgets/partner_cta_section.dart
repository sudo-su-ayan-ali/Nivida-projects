import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/state/navigation_state.dart';
import '../../../theme/app_theme.dart';
import 'organization_registration_dialog.dart';


class PartnerCtaSection extends StatelessWidget {
  final NavigationStore app;

  const PartnerCtaSection({
    super.key,
    required this.app,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.navy, AppTheme.navyLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.periwinkle.withAlpha(30),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'FOR ORGANIZATIONS',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.periwinkle,
                  letterSpacing: 0.08,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Become a Partner Hub',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.02,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Onboard your institution as a tenant. Get dedicated batches, custom branding, revenue dashboards, and Bhashini-powered multilingual content delivery for your students.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                color: Colors.white.withAlpha(180),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            const Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _FeaturePoint(
                  icon: Icons.verified,
                  label: 'Document Verification',
                ),
                _FeaturePoint(
                  icon: Icons.analytics_outlined,
                  label: 'Revenue Analytics',
                ),
                _FeaturePoint(
                  icon: Icons.language,
                  label: 'Bhashini AI',
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () async {
                final submitted = await showDialog<bool>(
                  context: context,
                  builder: (_) => const OrganizationRegistrationDialog(),
                );
                if (submitted == true && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Application submitted! A Super Admin will review your request.',
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.periwinkle,
                foregroundColor: AppTheme.navy,
              ),
              icon: const Icon(Icons.business_rounded, size: 18),
              label: const Text('Apply as Partner'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturePoint extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeaturePoint({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppTheme.periwinkle),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white.withAlpha(220),
          ),
        ),
      ],
    );
  }
}