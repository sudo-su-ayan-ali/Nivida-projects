import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/screens/Register%20screen/login_sheet.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/shared_widgets.dart';
import 'course_nav_dropdown.dart';
import 'hover_nav_link.dart';

class LandingHeader extends StatelessWidget {
  final NavigationStore app;
  final bool isDesktop;
  final ValueChanged<String>? onSelectCategory;
  final ValueChanged<String>? onSelectPopularCourse;
  

  const LandingHeader({
    super.key,
    required this.app,
    required this.isDesktop,
    this.onSelectCategory,
    this.onSelectPopularCourse,
  });

  void _openAuthModal(BuildContext context) {
    openLoginPopup(context, app);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _buildLogo(),
          if (isDesktop)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CoursesNavDropdown(
                  onSelectCategory: onSelectCategory,
                  onSelectPopularCourse: onSelectPopularCourse,
                ),
                const SizedBox(width: 24),
                const HoverNavLink(label: 'Live Workshops'),
                const SizedBox(width: 24),
                const HoverNavLink(label: 'Visual Learning'),
                const SizedBox(width: 24),
                const HoverNavLink(label: 'About'),
                const SizedBox(width: 24),
                const HoverNavLink(label: 'Contact'),
              ],
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // BhashiniSwitcher(
              //   activeCode: app.activeLanguage,
              //   onChanged: app.setLanguage,
              //   compact: true,
              // ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _openAuthModal(context),
                child: Text(
                  'Login',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ElevatedButton(
                onPressed: () => _openAuthModal(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                ),
                child: const Text('Register Now'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppTheme.navy,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.auto_awesome,
            color: AppTheme.periwinkle,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'ShikshaHub',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
      ],
    );
  }
}