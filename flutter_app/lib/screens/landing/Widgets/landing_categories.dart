import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class _CategoryItem {
  final String title;
  final IconData icon;
  final Color bg;
  final Color fg;
  final int count;

  const _CategoryItem({
    required this.title,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.count,
  });
}

class LandingCategories extends StatelessWidget {
  final bool isDesktop;
  final ValueChanged<String> onSelectCategory;

  const LandingCategories({
    super.key,
    required this.isDesktop,
    required this.onSelectCategory,
  });

  static const List<_CategoryItem> _categories = [
    _CategoryItem(
      title: 'Physics',
      icon: Icons.science_outlined,
      bg: AppTheme.skyBg,
      fg: AppTheme.skyFg,
      count: 12,
    ),
    _CategoryItem(
      title: 'Chemistry',
      icon: Icons.biotech_outlined,
      bg: AppTheme.mintBg,
      fg: AppTheme.mintFg,
      count: 8,
    ),
    _CategoryItem(
      title: 'Mathematics',
      icon: Icons.functions_rounded,
      bg: AppTheme.amberBg,
      fg: AppTheme.amberFg,
      count: 15,
    ),
    _CategoryItem(
      title: 'Biology',
      icon: Icons.eco_outlined,
      bg: AppTheme.iceBg,
      fg: AppTheme.iceFg,
      count: 6,
    ),
    _CategoryItem(
      title: 'Social Science',
      icon: Icons.public_outlined,
      bg: AppTheme.pinkBg,
      fg: AppTheme.pinkFg,
      count: 5,
    ),
    _CategoryItem(
      title: 'Computer Science',
      icon: Icons.code_rounded,
      bg: AppTheme.violetBg,
      fg: AppTheme.violetFg,
      count: 9,
    ),
    _CategoryItem(
      title: 'Economics',
      icon: Icons.trending_up_rounded,
      bg: AppTheme.yellowBg,
      fg: AppTheme.yellowFg,
      count: 4,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final crossCount = isDesktop ? 4 : 2;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth =
        (screenWidth - 40 - 12 * (crossCount - 1)) / crossCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Explore Top Categories',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
              letterSpacing: -0.02,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Browse courses by subject area',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: _categories.map((category) {
              return SizedBox(
                width: cardWidth,
                child: _CategoryCard(
                  item: category,
                  onTap: () => onSelectCategory(category.title),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final _CategoryItem item;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: item.bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(150),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(item.icon, size: 20, color: item.fg),
            ),
            const SizedBox(height: 12),
            Text(
              item.title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${item.count} courses',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: item.fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}