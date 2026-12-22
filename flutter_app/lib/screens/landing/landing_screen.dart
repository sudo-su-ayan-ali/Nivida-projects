import 'package:flutter/material.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/course_filter.dart';
import 'widgets/landing_categories.dart';
import 'widgets/landing_course_catalog.dart';
import 'widgets/landing_footer.dart';
import 'widgets/landing header.dart';
import 'widgets/landing_hero.dart';
import 'widgets/partner_cta_section.dart';

class LandingScreen extends StatefulWidget {
  final NavigationStore app;
  final CourseSessionStore app2;
  const LandingScreen({super.key, required this.app, required this.app2});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  late CourseFilter _filter;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _catalogKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _filter = CourseFilter();
    _filter.addListener(_onFilterChanged);
  }

  void _onFilterChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _filter.removeListener(_onFilterChanged);
    _filter.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<Course> get _filtered {
    return courses.where((c) {
      if (_filter.type != null && c.type != _filter.type) return false;
      if (_filter.category != 'All' && c.category != _filter.category) {
        return false;
      }
      if (_filter.search.isNotEmpty &&
          !c.title.toLowerCase().contains(_filter.search.toLowerCase()) &&
          !c.category.toLowerCase().contains(_filter.search.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
  }

  void _scrollToCatalog() {
    final targetContext = _catalogKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _handleSelectCategory(String category) {
    _filter.setCategory(category);
    _scrollToCatalog();
  }

  void _handleSelectPopularCourse(String courseTitle) {
    _filter.setSearch(courseTitle);
    _scrollToCatalog();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (ctx, constraints) {
            final isDesktop = constraints.maxWidth > 900;
            return CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: LandingHeader(
                    app: widget.app,
                    isDesktop: isDesktop,
                    onSelectCategory: _handleSelectCategory,
                    onSelectPopularCourse: _handleSelectPopularCourse,
                  ),
                ),
                SliverToBoxAdapter(
                  child: LandingHero(
                    app: widget.app,
                    isDesktop: isDesktop,
                    onBrowseCourses: _scrollToCatalog,
                  ),
                ),
                SliverToBoxAdapter(
                  child: LandingCategories(
                    isDesktop: isDesktop,
                    onSelectCategory: _handleSelectCategory,
                  ),
                ),
                SliverToBoxAdapter(
                  key: _catalogKey,
                  child: LandingCourseCatalog(
                    app: widget.app,
                    app2: widget.app2,
                    filter: _filter,
                    courses: _filtered,
                    isDesktop: isDesktop,
                  ),
                ),
                SliverToBoxAdapter(
                  child: PartnerCtaSection(app: widget.app),
                ),
                SliverToBoxAdapter(
                  child: LandingFooter(isDesktop: isDesktop),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}