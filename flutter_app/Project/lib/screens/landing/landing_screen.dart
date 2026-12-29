import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/course_filter.dart';
import 'Widgets/landing_categories.dart';
import 'Widgets/landing_course_catalog.dart';
import 'Widgets/landing_footer.dart';
import 'Widgets/landing header.dart';
import 'Widgets/landing_hero.dart';
import 'Widgets/partner_cta_section.dart';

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
  final GlobalKey _partnerKey = GlobalKey();
  final GlobalKey _footerKey = GlobalKey();
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    _filter = CourseFilter();
    _filter.addListener(_onFilterChanged);
    _syncCatalog();
  }

  Future<void> _syncCatalog() async {
    final changed = await PersistenceRepository().syncPlatformCourses();
    if (changed && mounted) setState(() {});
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

  void _scrollTo(GlobalKey key) {
    final targetContext = key.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _scrollToCatalog() => _scrollTo(_catalogKey);

  void _handleSelectCategory(String category) {
    _filter.setCategory(category);
    _scrollToCatalog();
  }

  void _handleSelectPopularCourse(String courseTitle) {
    _filter.setSearch(courseTitle);
    _scrollToCatalog();
  }

  void _handleSelectType(CourseType type) {
    _filter.setType(type);
    _scrollToCatalog();
  }

  @override
  Widget build(BuildContext context) {
    RealtimeSyncService? realtime;
    try {
      realtime = context.watch<RealtimeSyncService?>();
    } catch (_) {}
    if (realtime != null && realtime.revision != _lastSyncedRevision) {
      _lastSyncedRevision = realtime.revision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncCatalog();
      });
    }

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
                    onSelectLiveWorkshops: () => _handleSelectType(CourseType.live),
                    onSelectVisualLearning: () =>
                        _handleSelectType(CourseType.animation),
                    onSelectAbout: () => _scrollTo(_partnerKey),
                    onSelectContact: () => _scrollTo(_footerKey),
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
                  key: _partnerKey,
                  child: PartnerCtaSection(app: widget.app),
                ),
                SliverToBoxAdapter(
                  key: _footerKey,
                  child: LandingFooter(
                    isDesktop: isDesktop,
                    onBrowseCourses: _scrollToCatalog,
                    onSelectLiveWorkshops: () =>
                        _handleSelectType(CourseType.live),
                    onSelectPartner: () => _scrollTo(_partnerKey),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}