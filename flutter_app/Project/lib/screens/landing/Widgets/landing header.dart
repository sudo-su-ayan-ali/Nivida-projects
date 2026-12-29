import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/screens/Register%20screen/login_sheet.dart';
import 'package:shikshahub/state/navigation_state.dart';
import '../../../theme/app_theme.dart';
import 'course_nav_dropdown.dart';
import 'hover_nav_link.dart';

class LandingHeader extends StatelessWidget {
  final NavigationStore app;
  final bool isDesktop;
  final ValueChanged<String>? onSelectCategory;
  final ValueChanged<String>? onSelectPopularCourse;
  final VoidCallback? onSelectLiveWorkshops;
  final VoidCallback? onSelectVisualLearning;
  final VoidCallback? onSelectAbout;
  final VoidCallback? onSelectContact;

  const LandingHeader({
    super.key,
    required this.app,
    required this.isDesktop,
    this.onSelectCategory,
    this.onSelectPopularCourse,
    this.onSelectLiveWorkshops,
    this.onSelectVisualLearning,
    this.onSelectAbout,
    this.onSelectContact,
  });

  void _openAuthModal(BuildContext context) {
    openLoginPopup(context, app);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cream,
        border: Border(
          bottom: BorderSide(color: AppTheme.ink.withAlpha(12)),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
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
                      HoverNavLink(
                        label: 'Live Workshops',
                        onTap: onSelectLiveWorkshops,
                      ),
                      const SizedBox(width: 24),
                      HoverNavLink(
                        label: 'Visual Learning',
                        onTap: onSelectVisualLearning,
                      ),
                      const SizedBox(width: 24),
                      HoverNavLink(
                        label: 'About',
                        onTap: onSelectAbout,
                      ),
                      const SizedBox(width: 24),
                      HoverNavLink(
                        label: 'Contact',
                        onTap: onSelectContact,
                      ),
                    ],
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isDesktop)
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.menu_rounded, color: AppTheme.ink),
                        onSelected: (value) {
                          switch (value) {
                            case 'courses':
                              onSelectCategory?.call('All');
                              break;
                            case 'live':
                              onSelectLiveWorkshops?.call();
                              break;
                            case 'visual':
                              onSelectVisualLearning?.call();
                              break;
                            case 'about':
                              onSelectAbout?.call();
                              break;
                            case 'contact':
                              onSelectContact?.call();
                              break;
                          }
                        },
                        itemBuilder: (ctx) => const [
                          PopupMenuItem(value: 'courses', child: Text('Courses')),
                          PopupMenuItem(value: 'live', child: Text('Live Workshops')),
                          PopupMenuItem(value: 'visual', child: Text('Visual Learning')),
                          PopupMenuItem(value: 'about', child: Text('About')),
                          PopupMenuItem(value: 'contact', child: Text('Contact')),
                        ],
                      ),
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
          ),
        ),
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
          'VRLearners',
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
