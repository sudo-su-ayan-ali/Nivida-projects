import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';
import 'package:shikshahub/state/navigation_state.dart';


class LandingHero extends StatelessWidget {
  final NavigationStore app;
  final bool isDesktop;
  final VoidCallback onBrowseCourses;

  const LandingHero({
    super.key,
    required this.app,
    required this.isDesktop,
    required this.onBrowseCourses,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 48 : 24,
            40,
            isDesktop ? 48 : 24,
            40,
          ),
          decoration: BoxDecoration(
            color: AppTheme.navy,
            borderRadius: BorderRadius.circular(28),
          ),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: _buildHeroLeft()),
                    const SizedBox(width: 32),
                    Expanded(flex: 4, child: _buildHeroRight()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroLeft(),
                    const SizedBox(height: 32),
                    _buildHeroRight(),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeroLeft() {
    const avatarColors = [
      AppTheme.periwinkle,
      AppTheme.mintFg,
      AppTheme.amberFg,
      AppTheme.pinkFg,
    ];
    const avatarInitials = ['A', 'D', 'V', 'S'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(15),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withAlpha(20)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bolt_rounded,
                size: 14,
                color: AppTheme.periwinkle,
              ),
              const SizedBox(width: 6),
              Text(
                'Animation-Based Learning Platform',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withAlpha(220),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Learn Without\nLimits',
          style: GoogleFonts.plusJakartaSans(
            fontSize: isDesktop ? 52 : 38,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            height: 1.05,
            letterSpacing: -0.03,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Multi-tenant educational platform delivering live workshops, interactive animation-based modules, and tests — powered by Bhashini AI for multilingual access.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            color: Colors.white.withAlpha(170),
            height: 1.6,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton.icon(
              onPressed: onBrowseCourses,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.periwinkle,
                foregroundColor: AppTheme.navy,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
              ),
              icon: const Icon(Icons.explore_rounded, size: 18),
              label: const Text('Browse Courses'),
            ),
            OutlinedButton.icon(
              onPressed: app.showLoginSheet,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withAlpha(30)),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: const Text('Watch Demo'),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            ...List.generate(4, (i) {
              return Transform.translate(
                offset: Offset(-i * 12.0, 0),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: avatarColors[i],
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.navy, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    avatarInitials[i],
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ...List.generate(
                        5,
                        (_) => const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: AppTheme.amberFg,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '4.9',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'From 2.5k+ Reviews',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: Colors.white.withAlpha(140),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroRight() {
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 160,
              height: 200,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.periwinkle, AppTheme.lavender],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withAlpha(20)),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.navy,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 10,
                                color: AppTheme.amberFg,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'BEST',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 60),
                        Text(
                          'Dr. Ananya',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navy,
                          ),
                        ),
                        Text(
                          'Physics Mentor',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.navy.withAlpha(180),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.navy,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: AppTheme.periwinkle,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: -20,
              top: 40,
              child: Container(
                width: 140,
                height: 180,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.pinkBg, AppTheme.amberBg],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withAlpha(20)),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: 14,
                    left: 14,
                    right: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.navy,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.videocam_rounded,
                              size: 10,
                              color: AppTheme.pinkFg,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'VIDEO',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 50),
                      Text(
                        'Prof. Karthik',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.navy,
                        ),
                      ),
                      Text(
                        'Chemistry',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.navy.withAlpha(180),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(
              top: -10,
              right: 30,
              child: Icon(
                Icons.auto_awesome,
                color: AppTheme.amberFg,
                size: 24,
              ),
            ),
            const Positioned(
              bottom: -10,
              left: 30,
              child: Icon(
                Icons.star_rounded,
                color: AppTheme.periwinkle,
                size: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withAlpha(15)),
          ),
          child: Row(
            children: [
              _heroStat('100+', 'Courses'),
              Container(width: 1, height: 36, color: Colors.white.withAlpha(15)),
              _heroStat('50+', 'Mentors'),
              Container(width: 1, height: 36, color: Colors.white.withAlpha(15)),
              _heroStat('2L+', 'Students'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _heroStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.periwinkle,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: Colors.white.withAlpha(140),
            ),
          ),
        ],
      ),
    );
  }
}