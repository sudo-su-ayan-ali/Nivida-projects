import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/screens/coordinator/live_workshop_room.dart';
import 'package:shikshahub/screens/coordinator/widgets/ai_3d_studio_card.dart';
import 'package:shikshahub/screens/coordinator/widgets/coordinator_dashboard_components.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/platform_features_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/utils/file_picker_helper.dart';
import 'package:shikshahub/widgets/document_preview_dialog.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

export 'widgets/coordinator_dashboard_components.dart' show CoordinatorSection;

/// Redesigned multi-tab Coordinator Dashboard preserving all course management,
/// hybrid Server/Google Drive uploads, AI 3D studio, student analytics, payout
/// history, live workshop broadcasting, and persistent support chat workflows.
class CoordinatorScreen extends StatefulWidget {
  final NavigationStore app;
  const CoordinatorScreen({super.key, required this.app});

  @override
  State<CoordinatorScreen> createState() => _CoordinatorScreenState();
}

class _CoordinatorScreenState extends State<CoordinatorScreen> {
  CoordinatorSection _activeSection = CoordinatorSection.dashboard;
  bool _sidebarCollapsed = false;
  bool _syncing = false;
  String? _selectedCourseId;
  String _studentFilter = 'All';
  String _studentSearch = '';
  String _workshopFilter = 'All';
  final ScrollController _scrollController = ScrollController();
  final _chatController = TextEditingController();
  final List<({bool isSupport, String text})> _chatMessages = [
    (
      isSupport: true,
      text:
          'Hi Dr. Ananya! How can we help you today? You can ask about course management, student data, payouts, or live workshops.',
    ),
  ];
  List<({StudentProgress student, String courseTitle, String courseCode})>
      _liveStudentProgress = [];
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    _syncPersistedCoordinatorData();
  }

  Future<void> _syncPersistedCoordinatorData() async {
    if (mounted) setState(() => _syncing = true);
    final repo = PersistenceRepository();
    try {
      await repo.syncPlatformCourses();
      await repo.syncAssignedCourseMaterials();
      await repo.syncAssignedTestSeries();
      final liveStudents = await repo.fetchEnrolledStudentProgressForStaff();
      final helpMsgs = await repo.fetchCoordinatorHelpMessages();
      if (!mounted) return;
      setState(() {
        _liveStudentProgress = liveStudents;
        if (helpMsgs.isNotEmpty) {
          _chatMessages
            ..clear()
            ..add((
              isSupport: true,
              text: 'Hi! Synced your support conversation across sessions.',
            ))
            ..addAll(helpMsgs.map((m) => (isSupport: m.isSupport, text: m.text)));
        }
      });
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  void _selectSection(CoordinatorSection section, {bool closeDrawer = false}) {
    setState(() {
      _activeSection = section;
      _selectedCourseId = null;
    });
    if (closeDrawer) Navigator.pop(context);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _openCourseDetail(String courseId) {
    setState(() {
      _activeSection = CoordinatorSection.courses;
      _selectedCourseId = courseId;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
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
        if (mounted) _syncPersistedCoordinatorData();
      });
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < AppBreakpoints.tablet;
        if (isMobile) {
          return _buildMobileLayout();
        }
        return _buildDesktopLayout();
      },
    );
  }

  // ============================================================
  // Responsive Shell (Desktop Sidebar + Mobile Drawer / Nav Bar)
  // ============================================================

  Widget _buildDesktopLayout() {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SafeArea(
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _sidebarCollapsed ? 76 : 256,
              color: AppTheme.navy,
              child: SafeArea(
                right: false,
                child: _buildSidebarContent(isMobile: false),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  _buildDesktopTopBar(),
                  Expanded(child: _buildScrollBody(horizontalPadding: 28)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    final navSections = CoordinatorSection.values.take(5).toList();
    final isHelpActive = _activeSection == CoordinatorSection.help;
    final mobileIndex = _activeSection.index < navSections.length
        ? _activeSection.index
        : 0;

    return Scaffold(
      backgroundColor: AppTheme.cream,
      drawer: Drawer(
        backgroundColor: AppTheme.navy,
        child: SafeArea(child: _buildSidebarContent(isMobile: true)),
      ),
      appBar: AppBar(
        backgroundColor: AppTheme.cream,
        elevation: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppTheme.ink),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedCourseId != null
                  ? 'Course Studio'
                  : _activeSection.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            Text(
              'Dr. Ananya Rao · Coordinator',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: AppTheme.muted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Support Desk',
            onPressed: () => _selectSection(CoordinatorSection.help),
            style: isHelpActive
                ? IconButton.styleFrom(backgroundColor: AppTheme.lavender)
                : null,
            icon: Icon(
              isHelpActive
                  ? Icons.support_agent_rounded
                  : Icons.support_agent_outlined,
              color: isHelpActive ? AppTheme.periwinkleDark : AppTheme.ink,
              size: 21,
            ),
          ),
          IconButton(
            tooltip: 'Sync data',
            onPressed: _syncing ? null : _syncPersistedCoordinatorData,
            icon: Icon(
              Icons.refresh_rounded,
              color: _syncing ? AppTheme.muted : AppTheme.ink,
              size: 21,
            ),
          ),
          const NotificationBell(),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: _buildScrollBody(horizontalPadding: 16)),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        elevation: 0,
        selectedIndex: mobileIndex,
        indicatorColor:
            isHelpActive ? Colors.transparent : AppTheme.lavender,
        onDestinationSelected: (idx) => _selectSection(navSections[idx]),
        destinations: [
          for (final section in navSections)
            NavigationDestination(
              icon: Icon(section.icon),
              selectedIcon: Icon(
                isHelpActive ? section.icon : section.activeIcon,
              ),
              label: section.mobileLabel,
            ),
        ],
      ),
    );
  }

  Widget _buildScrollBody({required double horizontalPadding}) {
    return Container(
      color: AppTheme.cream,
      child: SingleChildScrollView(
        controller: _scrollController,
        child: MaxWidthBox(
          maxWidth: AppBreakpoints.dashboardMax,
          horizontalPadding: horizontalPadding,
          child: Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 36),
            child: _buildActiveSection(),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopTopBar() {
    final eyebrow =
        _selectedCourseId != null ? 'COURSE DETAIL STUDIO' : _activeSection.eyebrow;
    final subtitle = _selectedCourseId != null
        ? 'Manage videos, Server/Drive resources, AI 3D lab, and test series'
        : _activeSection.subtitle;
    final liveCount =
        liveWorkshops.where((w) => w.status == 'live').length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(220),
        border: Border(
          bottom: BorderSide(color: AppTheme.ink.withAlpha(8)),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: _selectedCourseId != null
                ? () => setState(() => _selectedCourseId = null)
                : widget.app.goLanding,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.creamDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.ink.withAlpha(10)),
              ),
              alignment: Alignment.center,
              child: Icon(
                _selectedCourseId != null
                    ? Icons.arrow_back_rounded
                    : Icons.home_rounded,
                size: 18,
                color: AppTheme.ink,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.periwinkleDark,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (liveCount > 0) ...[
            CoordinatorPillBadge(
              label: '$liveCount live now',
              color: AppTheme.rose,
              icon: Icons.radio_button_checked_rounded,
            ),
            const SizedBox(width: 10),
          ],
          OutlinedButton.icon(
            onPressed: _syncing ? null : _syncPersistedCoordinatorData,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.ink,
              side: BorderSide(color: AppTheme.ink.withAlpha(14)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(
              _syncing ? Icons.sync_rounded : Icons.refresh_rounded,
              size: 16,
            ),
            label: Text(
              _syncing ? 'Syncing...' : 'Sync',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const NotificationBell(),
        ],
      ),
    );
  }

  // ============================================================
  // Collapsible Navy Sidebar (Column, never ListView)
  // ============================================================

  Widget _buildSidebarContent({required bool isMobile}) {
    final compact = _sidebarCollapsed && !isMobile;
    final liveCount = liveWorkshops.where((w) => w.status == 'live').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 14 : 18,
            vertical: 18,
          ),
          child: Row(
            mainAxisAlignment:
                compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.periwinkle.withAlpha(65),
                      AppTheme.periwinkle.withAlpha(25),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.cast_for_education_rounded,
                  color: AppTheme.periwinkle,
                  size: 20,
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ShikshaHub',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'FACULTY STUDIO',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.periwinkle.withAlpha(210),
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isMobile)
                  InkWell(
                    onTap: () => setState(() => _sidebarCollapsed = true),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: Icon(
                        Icons.chevron_left_rounded,
                        color: Colors.white.withAlpha(140),
                        size: 18,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (!compact)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withAlpha(14)),
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppTheme.periwinkle.withAlpha(45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'AR',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: AppTheme.emerald,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.navy,
                              width: 1.8,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dr. Ananya Rao',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Lead Coordinator',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            color: Colors.white.withAlpha(135),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Divider(color: Colors.white.withAlpha(12), height: 1),
        const SizedBox(height: 14),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12),
          child: Column(
            children: [
              for (final section in CoordinatorSection.values)
                _navItem(
                  section: section,
                  isMobile: isMobile,
                  compact: compact,
                  badgeText: switch (section) {
                    CoordinatorSection.courses => '${assignedCourses.length}',
                    CoordinatorSection.liveWorkshop =>
                      liveCount > 0 ? 'LIVE' : null,
                    _ => null,
                  },
                  badgeColor: section == CoordinatorSection.liveWorkshop
                      ? AppTheme.rose
                      : AppTheme.periwinkle,
                ),
            ],
          ),
        ),
        const Spacer(),
        if (!isMobile && _sidebarCollapsed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Center(
              child: InkWell(
                onTap: () => setState(() => _sidebarCollapsed = false),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.all(compact ? 12 : 16),
          child: InkWell(
            onTap: widget.app.goLanding,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 0 : 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.redAccent.withAlpha(45)),
              ),
              child: Row(
                mainAxisAlignment:
                    compact ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 11),
                    Text(
                      'Logout',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _navItem({
    required CoordinatorSection section,
    required bool isMobile,
    required bool compact,
    String? badgeText,
    Color badgeColor = AppTheme.periwinkle,
  }) {
    final active = _activeSection == section;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selectSection(section, closeDrawer: isMobile),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.only(bottom: 5),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 0 : 13,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: active
                ? AppTheme.periwinkle.withAlpha(32)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: active
                ? Border.all(color: AppTheme.periwinkle.withAlpha(55))
                : null,
          ),
          child: Row(
            mainAxisAlignment:
                compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(
                active ? section.activeIcon : section.icon,
                size: 19,
                color: active
                    ? AppTheme.periwinkle
                    : Colors.white.withAlpha(135),
              ),
              if (!compact) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active
                          ? Colors.white
                          : Colors.white.withAlpha(175),
                    ),
                  ),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withAlpha(active ? 55 : 32),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: badgeColor == AppTheme.rose
                            ? Colors.white
                            : badgeColor,
                      ),
                    ),
                  )
                else if (active)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppTheme.periwinkle,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Active Section Switch
  // ============================================================

  Widget _buildActiveSection() {
    switch (_activeSection) {
      case CoordinatorSection.dashboard:
        return _buildDashboardSection();
      case CoordinatorSection.courses:
        return _selectedCourseId != null
            ? _buildCourseDetail()
            : _buildCoursesSection();
      case CoordinatorSection.students:
        return _buildStudentsSection();
      case CoordinatorSection.payout:
        return _buildPayoutSection();
      case CoordinatorSection.liveWorkshop:
        return _buildLiveWorkshopSection();
      case CoordinatorSection.help:
        return _buildHelpSection();
    }
  }

  List<({StudentProgress student, String courseTitle, bool isLive})>
      get _allStudents => [
            ..._liveStudentProgress.map(
              (e) => (
                student: e.student,
                courseTitle: e.courseTitle,
                isLive: true,
              ),
            ),
            ...assignedCourses.expand(
              (c) => c.students.map(
                (s) => (
                  student: s,
                  courseTitle: c.title,
                  isLive: false,
                ),
              ),
            ),
          ];

  // ============================================================
  // 1. Dashboard Overview Tab
  // ============================================================

  Widget _buildDashboardSection() {
    final totalCourses = assignedCourses.length;
    final totalStudents =
        assignedCourses.fold<int>(0, (s, c) => s + c.studentsCount);
    final totalActive =
        assignedCourses.fold<int>(0, (s, c) => s + c.activeStudents);
    final totalTests =
        assignedCourses.fold<int>(0, (s, c) => s + c.testSeriesCount);
    final avgProgress = totalCourses == 0
        ? 0
        : (assignedCourses.fold<int>(0, (s, c) => s + c.avgProgress) /
                totalCourses)
            .round();
    final liveCount = liveWorkshops.where((w) => w.status == 'live').length;

    final allMaterials = assignedCourses
        .expand((c) => c.materials.map((m) => (m, c.title)))
        .toList();
    final serverDocsCount = allMaterials
        .where((e) => e.$1.storagePath != null && e.$1.storagePath!.isNotEmpty)
        .length;
    final driveLinksCount = allMaterials
        .where((e) => e.$1.externalUrl != null && e.$1.externalUrl!.isNotEmpty)
        .length;
    final recentMaterials = allMaterials.take(5).toList();
    final allTests = assignedCourses
        .expand((c) => c.testSeries.map((t) => (t, c.title)))
        .toList();
    final roster = _allStudents;
    final atRiskCount =
        roster.where((e) => e.student.status == 'At Risk').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CoordinatorHeroBanner(
          totalCourses: totalCourses,
          totalStudents: totalStudents,
          totalActive: totalActive,
          totalTests: totalTests,
          avgProgress: avgProgress,
          liveCount: liveCount,
          serverDocsCount: serverDocsCount,
          driveLinksCount: driveLinksCount,
          onOpenCourses: () => _selectSection(CoordinatorSection.courses),
          onOpenWorkshops: () =>
              _selectSection(CoordinatorSection.liveWorkshop),
        ),
        const SizedBox(height: 18),
        CoordinatorKpiGrid(
          items: [
            (
              label: 'Leading Courses',
              value: '$totalCourses',
              delta: '+1',
              icon: Icons.menu_book_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Total Students',
              value: '$totalStudents',
              delta: '+8.2%',
              icon: Icons.people_alt_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'Active Students',
              value: '$totalActive',
              delta: '+5.1%',
              icon: Icons.trending_up_rounded,
              color: AppTheme.amberFg,
              positive: true,
            ),
            (
              label: 'Test Series',
              value: '$totalTests',
              delta: '+2',
              icon: Icons.quiz_rounded,
              color: AppTheme.violet,
              positive: true,
            ),
          ],
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (ctx, constraints) {
            final isWide = constraints.maxWidth >= 960;
            final leftColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CoordinatorSectionHeader(
                  title: 'My Assigned Courses',
                  subtitle:
                      'Select any course to manage lessons, uploads, 3D labs & tests',
                  trailing: CoordinatorPillBadge(
                    label: '$totalCourses assigned',
                    color: AppTheme.periwinkleDark,
                    backgroundColor: AppTheme.lavender,
                  ),
                ),
                const SizedBox(height: 12),
                for (final c in assignedCourses) ...[
                  CoordinatorCourseCard(
                    course: c,
                    onTap: () => _openCourseDetail(c.id),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 12),
                CoordinatorSectionHeader(
                  title: 'Recent Materials',
                  subtitle:
                      'Latest study documents and cloud media across courses',
                  trailing: CoordinatorPillBadge(
                    label: '${allMaterials.length} total',
                    color: AppTheme.inkSoft,
                    backgroundColor: AppTheme.creamDark,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.ink.withAlpha(9)),
                  ),
                  child: recentMaterials.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            'No materials uploaded yet.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              color: AppTheme.muted,
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            for (final item in recentMaterials)
                              CoordinatorMaterialRow(
                                material: item.$1,
                                courseName: item.$2,
                                onView: () =>
                                    showDocumentPreviewDialog(context, item.$1),
                                onDownload: () => _downloadMaterial(item.$1),
                              ),
                          ],
                        ),
                ),
              ],
            );

            final rightColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CoordinatorSectionHeader(
                  title: 'Cohort Pulse',
                  subtitle: 'Engagement health across enrolled learners',
                ),
                const SizedBox(height: 12),
                _buildCohortPulseCard(
                  active: totalActive,
                  total: totalStudents,
                  atRisk: atRiskCount,
                ),
                const SizedBox(height: 24),
                CoordinatorSectionHeader(
                  title: 'Test Series',
                  subtitle: 'Scheduled, live & completed assessments',
                  trailing: CoordinatorPillBadge(
                    label: '${allTests.length} sets',
                    color: AppTheme.violet,
                  ),
                ),
                const SizedBox(height: 12),
                if (allTests.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppTheme.ink.withAlpha(9)),
                    ),
                    child: Text(
                      'No tests configured yet.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppTheme.muted,
                      ),
                    ),
                  )
                else
                  for (final item in allTests)
                    CoordinatorTestSeriesCard(
                      test: item.$1,
                      courseName: item.$2,
                    ),
              ],
            );

            if (!isWide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  leftColumn,
                  const SizedBox(height: 24),
                  rightColumn,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: leftColumn),
                const SizedBox(width: 20),
                Expanded(flex: 4, child: rightColumn),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCohortPulseCard({
    required int active,
    required int total,
    required int atRisk,
  }) {
    final activePct = total == 0 ? 0 : ((active / total) * 100).round();
    final riskPct = total == 0 ? 0 : ((atRisk / total) * 100).round();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        children: [
          _pulseBreakdownRow(
            icon: Icons.check_circle_rounded,
            label: 'Active Learners',
            value: '$active',
            percent: activePct,
            color: AppTheme.emerald,
          ),
          const SizedBox(height: 14),
          _pulseBreakdownRow(
            icon: Icons.people_alt_rounded,
            label: 'Total Enrolled',
            value: '$total',
            percent: total > 0 ? 100 : 0,
            color: AppTheme.periwinkleDark,
          ),
          const SizedBox(height: 14),
          _pulseBreakdownRow(
            icon: Icons.warning_amber_rounded,
            label: 'At Risk',
            value: '$atRisk',
            percent: riskPct.clamp(4, 100),
            color: AppTheme.rose,
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _selectSection(CoordinatorSection.students),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.navy,
                side: BorderSide(color: AppTheme.ink.withAlpha(14)),
                padding: const EdgeInsets.symmetric(vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.analytics_outlined, size: 17),
              label: const Text('Inspect Student Roster'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pulseBreakdownRow({
    required IconData icon,
    required String label,
    required String value,
    required int percent,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color.withAlpha(18),
                borderRadius: BorderRadius.circular(9),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 15, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.inkSoft,
                ),
              ),
            ),
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: AppTheme.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0).toDouble(),
            minHeight: 5,
            backgroundColor: AppTheme.creamDark,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // 2. Courses Tab & Course Detail Studio
  // ============================================================

  Widget _buildCoursesSection() {
    final totalVideos =
        assignedCourses.fold<int>(0, (s, c) => s + c.videoCount);
    final totalMaterials =
        assignedCourses.fold<int>(0, (s, c) => s + c.materials.length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Your Courses',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppTheme.ink,
                letterSpacing: -0.02,
              ),
            ),
            CoordinatorPillBadge(
              label: '${assignedCourses.length} courses',
              color: AppTheme.periwinkleDark,
              backgroundColor: AppTheme.lavender,
            ),
            CoordinatorPillBadge(
              label: '$totalVideos videos',
              color: AppTheme.emerald,
            ),
            CoordinatorPillBadge(
              label: '$totalMaterials files',
              color: AppTheme.amberFg,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Click a course to upload videos, edit content, upload materials, publish 3D models, and conduct tests',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, c) {
            final cols = c.maxWidth >= 820 ? 2 : 1;
            const spacing = 14.0;
            final cardWidth = (c.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final course in assignedCourses)
                  SizedBox(
                    width: cardWidth,
                    child: CoordinatorCourseCard(
                      course: course,
                      expanded: true,
                      onTap: () => _openCourseDetail(course.id),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCourseDetail() {
    final course =
        assignedCourses.firstWhere((c) => c.id == _selectedCourseId);
    final ringValue = (course.avgProgress / 100).clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          onPressed: () => setState(() => _selectedCourseId = null),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppTheme.navy,
            backgroundColor: Colors.white,
            side: BorderSide(color: AppTheme.ink.withAlpha(14)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.arrow_back_rounded, size: 17),
          label: const Text('Back to Courses'),
        ),
        const SizedBox(height: 14),
        // Course hero banner
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.navy, Color(0xFF1E1B4B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.periwinkle.withAlpha(55)),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppTheme.periwinkle.withAlpha(35),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(course.emoji, style: const TextStyle(fontSize: 30)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CoordinatorPillBadge(
                      label: course.category,
                      color: AppTheme.periwinkle,
                      backgroundColor: Colors.white.withAlpha(20),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      course.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.02,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${course.studentsCount} students · ${course.activeStudents} active · ${course.videoCount}/${course.totalVideos} videos',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: Colors.white.withAlpha(175),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 58,
                height: 58,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: ringValue,
                      strokeWidth: 6,
                      backgroundColor: Colors.white.withAlpha(28),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.periwinkle,
                      ),
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Text(
                        '${course.avgProgress}%',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CoordinatorKpiGrid(
          items: [
            (
              label: 'Videos',
              value: '${course.videoCount}/${course.totalVideos}',
              delta: null,
              icon: Icons.play_circle_outline_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Materials',
              value: '${course.materials.length}',
              delta: null,
              icon: Icons.folder_outlined,
              color: AppTheme.amberFg,
              positive: true,
            ),
            (
              label: 'Students',
              value: '${course.studentsCount}',
              delta: null,
              icon: Icons.people_outline_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'Tests',
              value: '${course.testSeriesCount}',
              delta: null,
              icon: Icons.quiz_outlined,
              color: AppTheme.violet,
              positive: true,
            ),
          ],
        ),
        const SizedBox(height: 22),
        // Upload & Edit Studio Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.ink.withAlpha(9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CoordinatorSectionHeader(
                title: 'Upload Content',
                subtitle:
                    'Small documents (≤ 10 MB) upload to server; videos, photos & large files use Drive links',
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (ctx, c) {
                  final buttons = [
                    _uploadButton(
                      course,
                      'Upload Notes',
                      'notes',
                      Icons.note_add_outlined,
                      AppTheme.emerald,
                    ),
                    _uploadButton(
                      course,
                      'Upload Material',
                      'pdf',
                      Icons.upload_file_outlined,
                      AppTheme.amberFg,
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _openShareDriveLinkDialog(
                        course,
                        initialType: 'video',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.lavender,
                        foregroundColor: AppTheme.periwinkleDark,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.perm_media_outlined, size: 18),
                      label: Text(
                        'Video / Photo (Drive)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ];
                  if (c.maxWidth < 560) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        buttons[0],
                        const SizedBox(height: 10),
                        buttons[1],
                        const SizedBox(height: 10),
                        buttons[2],
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: buttons[0]),
                      const SizedBox(width: 10),
                      Expanded(child: buttons[1]),
                      const SizedBox(width: 10),
                      Expanded(child: buttons[2]),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (ctx, c) {
                  final driveBtn = OutlinedButton.icon(
                    onPressed: () => _openShareDriveLinkDialog(course),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.emerald,
                      side: BorderSide(color: AppTheme.emerald.withAlpha(120)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.add_to_drive_rounded, size: 18),
                    label: const Text(
                      'Share Google Drive Link (Notes / Video / PDF)',
                    ),
                  );
                  final editBtn = OutlinedButton.icon(
                    onPressed: () => _openEditCourseDialog(course),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.navy,
                      side: BorderSide(color: AppTheme.ink.withAlpha(24)),
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit Course Content'),
                  );
                  if (c.maxWidth < 620) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        driveBtn,
                        const SizedBox(height: 10),
                        editBtn,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(flex: 3, child: driveBtn),
                      const SizedBox(width: 10),
                      Expanded(flex: 2, child: editBtn),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        // AI 3D Interactive Model Studio
        const CoordinatorSectionHeader(
          title: 'AI 3D Interactive Lab',
          subtitle:
              'Generate interactive 3D models & step-by-step diagrams for students',
        ),
        const SizedBox(height: 12),
        Ai3dStudioCard(
          course: course,
          onNotify: _showCoordinatorMessage,
        ),
        const SizedBox(height: 22),
        // Course Materials
        CoordinatorSectionHeader(
          title: 'Course Materials',
          subtitle: 'Uploaded notes, documents, and shared cloud resources',
          trailing: CoordinatorPillBadge(
            label: '${course.materials.length} items',
            color: AppTheme.periwinkleDark,
            backgroundColor: AppTheme.lavender,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.ink.withAlpha(9)),
          ),
          child: course.materials.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No materials uploaded yet.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppTheme.muted,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (final m in course.materials)
                      CoordinatorMaterialRow(
                        material: m,
                        courseName: course.title,
                        onView: () => showDocumentPreviewDialog(context, m),
                        onDownload: () => _downloadMaterial(m),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 22),
        // Test series management
        const CoordinatorSectionHeader(
          title: 'Test Series',
          subtitle: 'Conduct, upload, and organize assessments for this course',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (ctx, c) {
            final buttons = [
              ElevatedButton.icon(
                onPressed: () => _openCreateTestDialog(course),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.navy,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create Test'),
              ),
              ElevatedButton.icon(
                onPressed: () => _uploadTestFile(course),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.lavender,
                  foregroundColor: AppTheme.periwinkleDark,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text('Upload Test File'),
              ),
              OutlinedButton.icon(
                onPressed: () => _openQuestionBankDialog(course),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.navy,
                  side: BorderSide(color: AppTheme.ink.withAlpha(20)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.quiz_outlined, size: 16),
                label: const Text('Question Bank'),
              ),
            ];
            if (c.maxWidth < 540) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  buttons[0],
                  const SizedBox(height: 10),
                  buttons[1],
                  const SizedBox(height: 10),
                  buttons[2],
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: buttons[0]),
                const SizedBox(width: 10),
                Expanded(child: buttons[1]),
                const SizedBox(width: 10),
                Expanded(child: buttons[2]),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        for (final t in course.testSeries)
          CoordinatorTestSeriesCard(test: t, courseName: course.title),
      ],
    );
  }

  Future<void> _downloadMaterial(CourseMaterial m) async {
    final res = await PersistenceRepository().accessMaterial(m, download: true);
    if (!mounted) return;
    _showCoordinatorMessage(res.message);
  }

  void _showCoordinatorMessage(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Widget _uploadButton(
    AssignedCourse course,
    String label,
    String materialType,
    IconData icon,
    Color color,
  ) {
    return ElevatedButton.icon(
      onPressed: () => _openUploadMaterialDialog(course, materialType, label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withAlpha(20),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _replaceAssignedCourse(AssignedCourse updated) {
    final idx = assignedCourses.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      setState(() {
        assignedCourses[idx] = updated;
      });
    }
  }

  Future<void> _openUploadMaterialDialog(
    AssignedCourse course,
    String materialType,
    String heading,
  ) async {
    String? fileTitle;
    String? fileSize;
    PickedFileResult? picked;

    try {
      picked = await pickMaterialFromDevice(materialType);
      if (picked == null) return;
      if (picked.shouldUseGoogleDrive) {
        if (!mounted) return;
        _showCoordinatorMessage(
          'Videos, photos, and files over 10 MB are hosted on Google Drive. Paste the Drive link below.',
        );
        await _openShareDriveLinkDialog(
          course,
          initialType: materialType == 'video'
              ? 'video'
              : (picked.isImageOrVideo ? 'photo' : materialType),
          initialTitle: picked.name,
        );
        return;
      }
      fileTitle = picked.name;
      fileSize = picked.sizeLabel;
    } on MissingPluginException {
      if (!mounted) return;
      final values = await showDialog<List<String>>(
        context: context,
        builder: (ctx) => _CoordinatorFieldsDialog(
          title: heading,
          confirmLabel: 'Upload',
          fields: [
            (label: 'Title', initialValue: '', keyboardType: null),
            (
              label: 'File Size',
              initialValue: materialType == 'video' ? '145 MB' : '2.4 MB',
              keyboardType: null,
            ),
          ],
        ),
      );
      if (values == null || values[0].trim().isEmpty) return;
      fileTitle = values[0].trim();
      fileSize = values[1].trim().isEmpty ? '1.0 MB' : values[1].trim();
    } on UnimplementedError {
      if (!mounted) return;
      final values = await showDialog<List<String>>(
        context: context,
        builder: (ctx) => _CoordinatorFieldsDialog(
          title: heading,
          confirmLabel: 'Upload',
          fields: [
            (label: 'Title', initialValue: '', keyboardType: null),
            (
              label: 'File Size',
              initialValue: materialType == 'video' ? '145 MB' : '2.4 MB',
              keyboardType: null,
            ),
          ],
        ),
      );
      if (values == null || values[0].trim().isEmpty) return;
      fileTitle = values[0].trim();
      fileSize = values[1].trim().isEmpty ? '1.0 MB' : values[1].trim();
    }

    final repo = PersistenceRepository();
    String? storagePath;
    if (picked != null) {
      if (picked.bytes == null || picked.bytes!.isEmpty) {
        if (mounted) {
          _showCoordinatorMessage(
            'Could not read "${picked.name}". Please pick a non-empty file and try again.',
          );
        }
        return;
      }
      storagePath = await repo.uploadDocumentToServer(
        courseCode: course.id,
        courseTitle: course.title,
        fileName: fileTitle,
        bytes: picked.bytes!,
        mimeType: picked.mimeType,
      );
      if (storagePath == null) {
        if (mounted) {
          _showCoordinatorMessage(
            'Upload failed: ${PersistenceRepository.lastUploadError ?? 'Please check your connection and try again.'}',
          );
        }
        return;
      }
    }

    final added = CourseMaterial(
      id: 'mat-${DateTime.now().millisecondsSinceEpoch}',
      title: fileTitle,
      type: materialType,
      size: fileSize,
      uploadedOn: 'Today',
      downloads: 0,
      storagePath: storagePath,
      mimeType: picked?.mimeType,
      sizeBytes: picked?.sizeBytes,
    );

    _replaceAssignedCourse(
      AssignedCourse(
        id: course.id,
        title: course.title,
        category: course.category,
        videoCount: materialType == 'video'
            ? course.videoCount + 1
            : course.videoCount,
        totalVideos: materialType == 'video'
            ? course.totalVideos + 1
            : course.totalVideos,
        studentsCount: course.studentsCount,
        activeStudents: course.activeStudents,
        avgProgress: course.avgProgress,
        testSeriesCount: course.testSeriesCount,
        materials: [added, ...course.materials],
        students: course.students,
        testSeries: course.testSeries,
        emoji: course.emoji,
      ),
    );
    await repo.saveCourseMaterial(
      courseIdOrTitle: course.id,
      courseTitle: course.title,
      material: added,
    );
    if (mounted) {
      _showCoordinatorMessage(
        storagePath != null
            ? 'Uploaded "${added.title}" to server — students can now download it.'
            : 'Uploaded "${added.title}" to ${course.title}.',
      );
    }
  }

  Future<void> _openShareDriveLinkDialog(
    AssignedCourse course, {
    String initialType = 'notes',
    String initialTitle = '',
  }) async {
    final res = await showDialog<({String type, String title, String url})>(
      context: context,
      builder: (_) => _ShareDriveLinkDialog(
        initialType: initialType,
        initialTitle: initialTitle,
      ),
    );
    if (res == null || !mounted) return;

    final added = CourseMaterial(
      id: 'mat-${DateTime.now().millisecondsSinceEpoch}',
      title: res.title,
      type: res.type,
      size: 'Google Drive',
      uploadedOn: 'Today',
      downloads: 0,
      externalUrl: res.url,
    );

    _replaceAssignedCourse(
      AssignedCourse(
        id: course.id,
        title: course.title,
        category: course.category,
        videoCount:
            res.type == 'video' ? course.videoCount + 1 : course.videoCount,
        totalVideos:
            res.type == 'video' ? course.totalVideos + 1 : course.totalVideos,
        studentsCount: course.studentsCount,
        activeStudents: course.activeStudents,
        avgProgress: course.avgProgress,
        testSeriesCount: course.testSeriesCount,
        materials: [added, ...course.materials],
        students: course.students,
        testSeries: course.testSeries,
        emoji: course.emoji,
      ),
    );
    await PersistenceRepository().saveCourseMaterial(
      courseIdOrTitle: course.id,
      courseTitle: course.title,
      material: added,
    );
    if (mounted) {
      _showCoordinatorMessage(
        'Shared Google Drive link "${added.title}" with students.',
      );
    }
  }

  Future<void> _openEditCourseDialog(AssignedCourse course) async {
    final values = await showDialog<List<String>>(
      context: context,
      builder: (ctx) => _CoordinatorFieldsDialog(
        title: 'Edit Course Content',
        confirmLabel: 'Save',
        fields: [
          (label: 'Course Title', initialValue: course.title, keyboardType: null),
          (label: 'Category', initialValue: course.category, keyboardType: null),
        ],
      ),
    );
    if (values == null || values[0].trim().isEmpty) return;
    final nextTitle = values[0].trim();
    final nextCat =
        values[1].trim().isEmpty ? course.category : values[1].trim();

    _replaceAssignedCourse(
      AssignedCourse(
        id: course.id,
        title: nextTitle,
        category: nextCat,
        videoCount: course.videoCount,
        totalVideos: course.totalVideos,
        studentsCount: course.studentsCount,
        activeStudents: course.activeStudents,
        avgProgress: course.avgProgress,
        testSeriesCount: course.testSeriesCount,
        materials: course.materials,
        students: course.students,
        testSeries: course.testSeries,
        emoji: course.emoji,
      ),
    );

    final repo = PersistenceRepository();
    final matchIdx = courses.indexWhere(
      (c) =>
          c.id == course.id ||
          c.title.toLowerCase() == course.title.toLowerCase(),
    );
    if (matchIdx != -1) {
      final updatedCourse = courses[matchIdx].copyWith(
        title: nextTitle,
        category: nextCat,
      );
      courses[matchIdx] = updatedCourse;
      await repo.upsertPlatformCourse(updatedCourse);
    }
    await repo.notifyCourseUpdated(
      courseIdOrTitle: course.id,
      courseTitle: nextTitle,
      summary: 'Course details updated ($nextTitle · $nextCat).',
    );
    if (mounted) {
      _showCoordinatorMessage('Updated "$nextTitle" & synced with students.');
    }
  }

  Future<void> _openCreateTestDialog(AssignedCourse course) async {
    final values = await showDialog<List<String>>(
      context: context,
      builder: (ctx) => const _CoordinatorFieldsDialog(
        title: 'Create Test',
        confirmLabel: 'Create',
        fields: [
          (label: 'Test Title', initialValue: '', keyboardType: null),
          (
            label: 'Questions',
            initialValue: '20',
            keyboardType: TextInputType.number,
          ),
          (label: 'Duration', initialValue: '45 min', keyboardType: null),
        ],
      ),
    );
    if (values == null || values[0].trim().isEmpty) return;

    final created = TestSeriesInfo(
      id: 'ts-${DateTime.now().millisecondsSinceEpoch}',
      title: values[0].trim(),
      questions: int.tryParse(values[1].trim()) ?? 20,
      duration: values[2].trim().isEmpty ? '45 min' : values[2].trim(),
      scheduledOn: 'Upcoming',
      attempts: 0,
      status: 'scheduled',
      avgScore: 0,
    );

    _replaceAssignedCourse(
      AssignedCourse(
        id: course.id,
        title: course.title,
        category: course.category,
        videoCount: course.videoCount,
        totalVideos: course.totalVideos,
        studentsCount: course.studentsCount,
        activeStudents: course.activeStudents,
        avgProgress: course.avgProgress,
        testSeriesCount: course.testSeriesCount + 1,
        materials: course.materials,
        students: course.students,
        testSeries: [created, ...course.testSeries],
        emoji: course.emoji,
      ),
    );
    PersistenceRepository().upsertTestSeries(
      courseTitle: course.title,
      item: created,
    );
    _showCoordinatorMessage('Created test "${created.title}".');
  }

  Future<void> _uploadTestFile(AssignedCourse course) async {
    String? title;
    PickedFileResult? picked;
    try {
      picked = await pickMaterialFromDevice('test');
      if (picked == null) return;
      if (picked.shouldUseGoogleDrive) {
        if (!mounted) return;
        _showCoordinatorMessage(
          'Files over 10 MB should be shared via Google Drive link.',
        );
        await _openShareDriveLinkDialog(
          course,
          initialType: 'pdf',
          initialTitle: picked.name,
        );
        return;
      }
      title = picked.name;
    } on MissingPluginException {
      if (!mounted) return;
      final values = await showDialog<List<String>>(
        context: context,
        builder: (ctx) => const _CoordinatorFieldsDialog(
          title: 'Upload Test File',
          confirmLabel: 'Upload',
          fields: [
            (label: 'Test File Name', initialValue: '', keyboardType: null),
          ],
        ),
      );
      if (values == null || values[0].trim().isEmpty) return;
      title = values[0].trim();
    } on UnimplementedError {
      if (!mounted) return;
      final values = await showDialog<List<String>>(
        context: context,
        builder: (ctx) => const _CoordinatorFieldsDialog(
          title: 'Upload Test File',
          confirmLabel: 'Upload',
          fields: [
            (label: 'Test File Name', initialValue: '', keyboardType: null),
          ],
        ),
      );
      if (values == null || values[0].trim().isEmpty) return;
      title = values[0].trim();
    }

    final repo = PersistenceRepository();
    String? storagePath;
    if (picked != null) {
      if (picked.bytes == null || picked.bytes!.isEmpty) {
        if (mounted) {
          _showCoordinatorMessage(
            'Could not read "${picked.name}". Please pick a non-empty file and try again.',
          );
        }
        return;
      }
      storagePath = await repo.uploadDocumentToServer(
        courseCode: course.id,
        courseTitle: course.title,
        fileName: title,
        bytes: picked.bytes!,
        mimeType: picked.mimeType,
      );
      if (storagePath == null) {
        if (mounted) {
          _showCoordinatorMessage(
            'Upload failed: ${PersistenceRepository.lastUploadError ?? 'Please check your connection and try again.'}',
          );
        }
        return;
      }
    }

    final tsId = 'ts-${DateTime.now().millisecondsSinceEpoch}';
    final created = TestSeriesInfo(
      id: tsId,
      title: title,
      questions: 25,
      duration: '45 min',
      scheduledOn: 'Uploaded',
      attempts: 0,
      status: 'scheduled',
      avgScore: 0,
      storagePath: storagePath,
    );

    final mat = CourseMaterial(
      id: 'mat-$tsId',
      title: title,
      type: 'test',
      size: picked?.sizeLabel ?? 'Server Doc',
      uploadedOn: 'Today',
      downloads: 0,
      storagePath: storagePath,
      mimeType: picked?.mimeType,
      sizeBytes: picked?.sizeBytes,
    );

    _replaceAssignedCourse(
      AssignedCourse(
        id: course.id,
        title: course.title,
        category: course.category,
        videoCount: course.videoCount,
        totalVideos: course.totalVideos,
        studentsCount: course.studentsCount,
        activeStudents: course.activeStudents,
        avgProgress: course.avgProgress,
        testSeriesCount: course.testSeriesCount + 1,
        materials: [mat, ...course.materials],
        students: course.students,
        testSeries: [created, ...course.testSeries],
        emoji: course.emoji,
      ),
    );
    await repo.upsertTestSeries(
      courseTitle: course.title,
      item: created,
      courseId: course.id,
    );
    await repo.saveCourseMaterial(
      courseIdOrTitle: course.id,
      courseTitle: course.title,
      material: mat,
    );
    if (mounted) {
      _showCoordinatorMessage('Uploaded test "${created.title}".');
    }
  }

  void _openQuestionBankDialog(AssignedCourse course) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${course.title} — Question Bank'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${course.testSeries.length} test sets configured for this course:',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 12),
                ...course.testSeries.map(
                  (t) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.quiz_outlined, size: 18),
                    title: Text(t.title),
                    subtitle: Text('${t.questions} questions • ${t.duration}'),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _openUploadMaterialDialog(course, 'test', 'Upload Question Bank');
            },
            icon: const Icon(Icons.upload_file_outlined, size: 18),
            label: const Text('Upload Question Bank'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 3. Students Progress Tab
  // ============================================================

  Widget _buildStudentsSection() {
    final allStudents = _allStudents;
    final activeCount =
        allStudents.where((s) => s.student.status == 'Active').length;
    final atRiskCount =
        allStudents.where((s) => s.student.status == 'At Risk').length;
    final avgScore = allStudents.isEmpty
        ? '0.0'
        : (allStudents.fold<int>(0, (sum, s) => sum + s.student.avgScore) /
                allStudents.length)
            .toStringAsFixed(1);

    final filteredStudents = allStudents.where((item) {
      final s = item.student;
      final courseName = item.courseTitle;
      if (_studentFilter != 'All' && s.status != _studentFilter) return false;
      if (_studentSearch.trim().isNotEmpty) {
        final q = _studentSearch.trim().toLowerCase();
        return s.name.toLowerCase().contains(q) ||
            courseName.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Student Progress',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Track learner engagement, course completion, and test series results across your cohort',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 18),
        CoordinatorKpiGrid(
          items: [
            (
              label: 'Total Students',
              value: '${allStudents.length}',
              delta: null,
              icon: Icons.people_alt_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Active',
              value: '$activeCount',
              delta: '+5%',
              icon: Icons.check_circle_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'At Risk',
              value: '$atRiskCount',
              delta: '$atRiskCount alert',
              icon: Icons.warning_amber_rounded,
              color: AppTheme.amberFg,
              positive: false,
            ),
            (
              label: 'Avg Score',
              value: avgScore,
              delta: '+2.1',
              icon: Icons.emoji_events_rounded,
              color: AppTheme.violet,
              positive: true,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.ink.withAlpha(9)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CoordinatorFilterChipStrip(
                options: const ['All', 'Active', 'At Risk', 'Inactive'],
                selected: _studentFilter,
                onSelected: (label) => setState(() => _studentFilter = label),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (val) => setState(() => _studentSearch = val),
                  decoration: InputDecoration(
                    hintText: 'Search student or course...',
                    hintStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppTheme.muted,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 18,
                      color: AppTheme.muted,
                    ),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    filled: true,
                    fillColor: AppTheme.creamDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        CoordinatorSectionHeader(
          title: 'Student List',
          subtitle: 'Click a learner to inspect detailed progress and send reminders',
          trailing: CoordinatorPillBadge(
            label: '${filteredStudents.length} shown',
            color: AppTheme.periwinkleDark,
            backgroundColor: AppTheme.lavender,
          ),
        ),
        const SizedBox(height: 12),
        if (filteredStudents.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.ink.withAlpha(9)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.person_search_rounded,
                  size: 32,
                  color: AppTheme.muted,
                ),
                const SizedBox(height: 8),
                Text(
                  'No students match the current filter.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          )
        else
          for (final item in filteredStudents)
            CoordinatorStudentCard(
              student: item.student,
              courseName: item.courseTitle,
              isLiveSynced: item.isLive,
              onTap: () =>
                  _openStudentDetailDialog(item.student, item.courseTitle),
            ),
      ],
    );
  }

  void _openStudentDetailDialog(StudentProgress s, String courseName) {
    final statusColor = switch (s.status) {
      'Active' => AppTheme.emerald,
      'At Risk' => AppTheme.rose,
      _ => AppTheme.muted,
    };

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.periwinkle, AppTheme.lavender],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                s.avatar,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.navy,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                s.name,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 390,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  CoordinatorPillBadge(
                    label: courseName,
                    color: AppTheme.periwinkleDark,
                    backgroundColor: AppTheme.lavender,
                  ),
                  CoordinatorPillBadge(
                    label: s.status,
                    color: statusColor,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Course Progress: ${s.progress}%',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              ProgressMeter(value: s.progress, height: 7),
              const SizedBox(height: 16),
              _dialogMetricLine('Tests Completed', '${s.testsCompleted}'),
              _dialogMetricLine('Average Score', '${s.avgScore}%'),
              _dialogMetricLine('Last Active', s.lastActive),
              _dialogMetricLine('Status', s.status),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              PersistenceRepository().sendStudentReminder(
                courseTitle: courseName,
                studentName: s.name,
              );
              _showCoordinatorMessage('Sent progress reminder to ${s.name}.');
            },
            child: const Text('Send Reminder'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.navy,
              foregroundColor: Colors.white,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _dialogMetricLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: AppTheme.muted,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.ink,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 4. Payout Tab
  // ============================================================

  Widget _buildPayoutSection() {
    const currentSalary = 85000;
    final totalEarned = payoutHistory.fold<int>(0, (s, p) => s + p.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payout & Salary',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Your monthly compensation schedule and payout ledger',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 18),
        const CoordinatorPayoutHero(
          currentSalary: currentSalary,
          nextPayoutDate: 'Sep 15',
        ),
        const SizedBox(height: 18),
        CoordinatorKpiGrid(
          desktopColumns: 3,
          items: [
            (
              label: 'Total Earned',
              value: formatINR(totalEarned),
              delta: null,
              icon: Icons.account_balance_wallet_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'Monthly Salary',
              value: formatINR(currentSalary),
              delta: null,
              icon: Icons.payments_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Next Payout',
              value: 'Sep 15',
              delta: 'On schedule',
              icon: Icons.event_rounded,
              color: AppTheme.amberFg,
              positive: true,
            ),
          ],
        ),
        const SizedBox(height: 24),
        const CoordinatorSectionHeader(
          title: 'Payout History',
          subtitle: 'Salary disbursements over the last 6 months',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (ctx, c) {
            final compact = c.maxWidth < 560;
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.ink.withAlpha(9)),
              ),
              child: Column(
                children: [
                  if (!compact)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: const BoxDecoration(
                        color: AppTheme.creamDark,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'MONTH',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.muted,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'AMOUNT',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.muted,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'PAID ON',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.muted,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 1,
                            child: Text(
                              'STATUS',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.muted,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final p in payoutHistory)
                    CoordinatorPayoutRow(record: p, compact: compact),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ============================================================
  // 5. Live Workshops Tab
  // ============================================================

  Widget _buildLiveWorkshopSection() {
    final liveCount = liveWorkshops.where((w) => w.status == 'live').length;
    final upcomingCount =
        liveWorkshops.where((w) => w.status == 'upcoming').length;

    final filtered = liveWorkshops.where((w) {
      if (_workshopFilter == 'All') return true;
      return w.status.toLowerCase() == _workshopFilter.toLowerCase();
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Workshops',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.ink,
                    letterSpacing: -0.02,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Schedule, notify learners, and launch interactive live classes',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: () => _showCreateWorkshopModal(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.navy,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Schedule Live'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            CoordinatorFilterChipStrip(
              options: const ['All', 'Live', 'Upcoming', 'Completed', 'Draft'],
              selected: _workshopFilter,
              onSelected: (val) => setState(() => _workshopFilter = val),
            ),
            if (liveCount > 0)
              CoordinatorPillBadge(
                label: '$liveCount live',
                color: AppTheme.rose,
                icon: Icons.radio_button_checked_rounded,
              ),
            CoordinatorPillBadge(
              label: '$upcomingCount upcoming',
              color: AppTheme.amberFg,
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (filtered.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.ink.withAlpha(9)),
            ),
            child: Center(
              child: Text(
                'No workshops in this status yet.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppTheme.muted,
                ),
              ),
            ),
          )
        else
          for (final w in filtered)
            CoordinatorWorkshopCard(
              workshop: w,
              onStartLive: () => _launchLiveWorkshopRoom(w),
              onEdit: () => _showCreateWorkshopModal(existing: w),
              onDuplicate: () {
                final idx =
                    liveWorkshops.indexWhere((item) => item.id == w.id);
                if (idx == -1) return;
                setState(() {
                  liveWorkshops.insert(
                    idx + 1,
                    LiveWorkshop(
                      id: 'lw-${DateTime.now().millisecondsSinceEpoch}',
                      title: '${w.title} (Copy)',
                      scheduledOn: w.scheduledOn,
                      duration: w.duration,
                      registered: 0,
                      status: 'draft',
                    ),
                  );
                });
                _showCoordinatorMessage('Duplicated "${w.title}".');
              },
              onDelete: () {
                final idx =
                    liveWorkshops.indexWhere((item) => item.id == w.id);
                if (idx == -1) return;
                setState(() => liveWorkshops.removeAt(idx));
                _showCoordinatorMessage('Deleted "${w.title}".');
              },
              onNotify: () => _showCoordinatorMessage(
                'Notified ${w.registered} students about "${w.title}".',
              ),
              onViewRecording: () => _showCoordinatorMessage(
                'Recording ready for "${w.title}" (${w.recordingUrl ?? 'available'}).',
              ),
              onPublish: () {
                final idx =
                    liveWorkshops.indexWhere((item) => item.id == w.id);
                if (idx == -1) return;
                setState(() {
                  liveWorkshops[idx] = LiveWorkshop(
                    id: w.id,
                    title: w.title,
                    scheduledOn: w.scheduledOn,
                    duration: w.duration,
                    registered: w.registered,
                    status: 'upcoming',
                    recordingUrl: w.recordingUrl,
                  );
                });
                _showCoordinatorMessage('Published workshop "${w.title}".');
              },
            ),
      ],
    );
  }

  String _resolveWorkshopCourseCode(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('chemistry') ||
        lower.contains('organic') ||
        lower.contains('optics')) {
      return 'c2';
    }
    if (lower.contains('biology')) return 'c3';
    if (lower.contains('algebra') || lower.contains('math')) return 'c4';
    return 'c1';
  }

  Future<void> _launchLiveWorkshopRoom(LiveWorkshop workshop) async {
    final courseCode = _resolveWorkshopCourseCode(workshop.title);
    final idx = liveWorkshops.indexWhere((item) => item.id == workshop.id);
    if (idx != -1 && workshop.status != 'live') {
      setState(() {
        liveWorkshops[idx] = LiveWorkshop(
          id: workshop.id,
          title: workshop.title,
          scheduledOn: workshop.scheduledOn,
          duration: workshop.duration,
          registered: workshop.registered,
          status: 'live',
          recordingUrl: workshop.recordingUrl,
        );
      });
    }
    try {
      await PlatformFeaturesRepository().publishLiveWorkshop(
        title: workshop.title,
        duration: workshop.duration,
        isLive: true,
        courseCode: courseCode,
      );
    } catch (_) {}

    if (!mounted) return;
    final result = await Navigator.of(context).push<LiveWorkshopSessionResult>(
      MaterialPageRoute(
        builder: (_) => LiveWorkshopRoomScreen(workshop: workshop),
      ),
    );
    if (!mounted) return;

    try {
      await PlatformFeaturesRepository().publishLiveWorkshop(
        title: workshop.title,
        duration: workshop.duration,
        isLive: false,
        courseCode: courseCode,
      );
    } catch (_) {}

    final endIdx = liveWorkshops.indexWhere((item) => item.id == workshop.id);
    if (result != null && result.ended) {
      if (endIdx != -1) {
        setState(() {
          liveWorkshops[endIdx] = LiveWorkshop(
            id: workshop.id,
            title: workshop.title,
            scheduledOn: workshop.scheduledOn,
            duration: workshop.duration,
            registered: workshop.registered,
            status: 'completed',
            recordingUrl: result.recordingUrl ?? 'available',
          );
        });
      }
      _showCoordinatorMessage(
        'Live session "${workshop.title}" ended & screen recording saved.',
      );
    } else if (endIdx != -1) {
      setState(() {
        liveWorkshops[endIdx] = LiveWorkshop(
          id: workshop.id,
          title: workshop.title,
          scheduledOn: workshop.scheduledOn,
          duration: workshop.duration,
          registered: workshop.registered,
          status: 'upcoming',
          recordingUrl: workshop.recordingUrl,
        );
      });
    }
  }

  Future<void> _showCreateWorkshopModal({LiveWorkshop? existing}) async {
    final result = await showModalBottomSheet<LiveWorkshop>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _WorkshopModalSheet(existing: existing),
    );

    if (result == null || !mounted) return;
    setState(() {
      if (existing == null) {
        liveWorkshops.insert(0, result);
      } else {
        final idx = liveWorkshops.indexWhere((item) => item.id == existing.id);
        if (idx != -1) liveWorkshops[idx] = result;
      }
    });
    PersistenceRepository().upsertScheduledWorkshop(result);
    _showCoordinatorMessage(
      existing == null
          ? 'Workshop "${result.title}" scheduled!'
          : 'Updated "${result.title}".',
    );
  }

  // ============================================================
  // 6. Help & Chat Tab
  // ============================================================

  void _sendChatMessage() {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _chatMessages.add((isSupport: false, text: text));
      _chatMessages.add((
        isSupport: true,
        text: 'Thanks for reaching out! Our support team received: "$text".',
      ));
      _chatController.clear();
    });
    PersistenceRepository().sendCoordinatorHelpMessage(text);
  }

  Widget _buildHelpSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Help & Chat',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Get direct support, browse coordinator guides, and check quick answers',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (ctx, c) {
            final cols = c.maxWidth >= 700 ? 3 : 1;
            const spacing = 12.0;
            final width = (c.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(
                  width: width,
                  child: CoordinatorHelpCard(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Live Chat',
                    subtitle: 'Message the support desk',
                    color: AppTheme.periwinkleDark,
                    onTap: () => _showCoordinatorMessage(
                      'Support team is online below — type your question in chat.',
                    ),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: CoordinatorHelpCard(
                    icon: Icons.menu_book_rounded,
                    title: 'Documentation',
                    subtitle: 'Coordinator guides & tips',
                    color: AppTheme.emerald,
                    onTap: () => _showCoordinatorMessage(
                      'See the Frequently Asked Questions panel for quick guides.',
                    ),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: CoordinatorHelpCard(
                    icon: Icons.play_circle_outline_rounded,
                    title: 'Video Tutorials',
                    subtitle: 'Studio walkthrough clips',
                    color: AppTheme.amberFg,
                    onTap: () => _showCoordinatorMessage(
                      'Walkthrough clips are available inside your assigned Course Studio.',
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final chatCard = Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.ink.withAlpha(9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppTheme.lavender,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.support_agent_rounded,
                          color: AppTheme.navy,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Support Team',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.ink,
                              ),
                            ),
                            Text(
                              'Usually replies in 5 minutes',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                color: AppTheme.emerald,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const CoordinatorPillBadge(
                        label: 'Online',
                        color: AppTheme.emerald,
                        icon: Icons.circle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  for (final msg in _chatMessages)
                    CoordinatorChatBubble(
                      isSupport: msg.isSupport,
                      text: msg.text,
                    ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.creamDark,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppTheme.ink.withAlpha(10)),
                    ),
                    child: TextField(
                      controller: _chatController,
                      onSubmitted: (_) => _sendChatMessage(),
                      decoration: InputDecoration(
                        hintText: 'Type your message...',
                        hintStyle: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: AppTheme.muted,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        suffixIcon: IconButton(
                          onPressed: _sendChatMessage,
                          icon: const Icon(
                            Icons.send_rounded,
                            color: AppTheme.periwinkleDark,
                            size: 19,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );

            final faqCard = Material(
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
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final f in _faqs)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        shape: const Border(),
                        collapsedShape: Border(
                          bottom: BorderSide(color: AppTheme.ink.withAlpha(7)),
                        ),
                        title: Text(
                          f.$1,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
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
                                f.$2,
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
            );

            if (!isWide) {
              return Column(
                children: [
                  chatCard,
                  const SizedBox(height: 18),
                  faqCard,
                ],
              );
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: chatCard),
                const SizedBox(width: 18),
                Expanded(flex: 4, child: faqCard),
              ],
            );
          },
        ),
      ],
    );
  }

  final List<(String, String)> _faqs = const [
    (
      'How do I upload videos?',
      'Open your course inside the Course Studio and use "Video / Photo (Drive)" or paste a shared Drive link.',
    ),
    (
      'How do I create a test series?',
      'Navigate to a course detail page and click "Create Test" or "Upload Test File" in the Test Series section.',
    ),
    (
      'When will I receive my payout?',
      'Payouts are processed on the 15th of each month. Check the Payout section for your history.',
    ),
    (
      'How do I start a live workshop?',
      'Go to the Live Workshop section, schedule a workshop, and click "Start Live Now" when it\'s time.',
    ),
  ];
}

class _WorkshopModalSheet extends StatefulWidget {
  final LiveWorkshop? existing;

  const _WorkshopModalSheet({this.existing});

  @override
  State<_WorkshopModalSheet> createState() => _WorkshopModalSheetState();
}

class _WorkshopModalSheetState extends State<_WorkshopModalSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _dateCtrl;
  late final TextEditingController _timeCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _courseCtrl;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final dateParts = existing?.scheduledOn.split(',') ?? [];
    _titleCtrl = TextEditingController(text: existing?.title ?? '');
    _dateCtrl = TextEditingController(
      text: dateParts.isNotEmpty ? dateParts.first.trim() : 'Sep 16, 2026',
    );
    _timeCtrl = TextEditingController(
      text: dateParts.length > 1 ? dateParts.last.trim() : '5:00 PM',
    );
    _durationCtrl = TextEditingController(text: existing?.duration ?? '90 min');
    _courseCtrl = TextEditingController(text: 'Newtonian Mechanics');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _dateCtrl.dispose();
    _timeCtrl.dispose();
    _durationCtrl.dispose();
    _courseCtrl.dispose();
    super.dispose();
  }

  Widget _field(String label, String hint, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppBreakpoints.formMax),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppTheme.ink.withAlpha(30),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    existing == null ? 'Schedule Live Workshop' : 'Edit Workshop',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _field(
                    'Workshop Title',
                    'e.g., Mechanics Doubt Session',
                    _titleCtrl,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _field('Date', 'Sep 16, 2026', _dateCtrl),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _field('Time', '5:00 PM', _timeCtrl)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _field('Duration', '90 min', _durationCtrl),
                  const SizedBox(height: 12),
                  _field('Course', 'Newtonian Mechanics', _courseCtrl),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final title = _titleCtrl.text.trim();
                        if (title.isEmpty) return;
                        Navigator.pop(
                          context,
                          LiveWorkshop(
                            id: existing?.id ??
                                'lw-${DateTime.now().millisecondsSinceEpoch}',
                            title: title,
                            scheduledOn:
                                '${_dateCtrl.text.trim()}, ${_timeCtrl.text.trim()}',
                            duration: _durationCtrl.text.trim().isEmpty
                                ? '90 min'
                                : _durationCtrl.text.trim(),
                            registered: existing?.registered ?? 0,
                            status: existing?.status ?? 'upcoming',
                            recordingUrl: existing?.recordingUrl,
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.navy,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: Text(
                        existing == null
                            ? 'Schedule Workshop'
                            : 'Save Workshop',
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoordinatorFieldsDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final List<({String label, String initialValue, TextInputType? keyboardType})>
      fields;

  const _CoordinatorFieldsDialog({
    required this.title,
    required this.confirmLabel,
    required this.fields,
  });

  @override
  State<_CoordinatorFieldsDialog> createState() =>
      _CoordinatorFieldsDialogState();
}

class _CoordinatorFieldsDialogState extends State<_CoordinatorFieldsDialog> {
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = widget.fields
        .map((f) => TextEditingController(text: f.initialValue))
        .toList();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < widget.fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            TextField(
              controller: _controllers[i],
              keyboardType: widget.fields[i].keyboardType,
              decoration: InputDecoration(labelText: widget.fields[i].label),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(
            context,
            _controllers.map((c) => c.text).toList(),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _ShareDriveLinkDialog extends StatefulWidget {
  final String initialType;
  final String initialTitle;
  const _ShareDriveLinkDialog({
    this.initialType = 'notes',
    this.initialTitle = '',
  });

  @override
  State<_ShareDriveLinkDialog> createState() => _ShareDriveLinkDialogState();
}

class _ShareDriveLinkDialogState extends State<_ShareDriveLinkDialog> {
  late final TextEditingController _titleCtrl;
  final _urlCtrl = TextEditingController();
  late String _selectedType;
  String? _error;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _selectedType = const {'notes', 'video', 'photo', 'pdf', 'assignment'}
            .contains(widget.initialType)
        ? widget.initialType
        : 'notes';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final url = PersistenceRepository.normalizeResourceUrl(_urlCtrl.text);
    if (title.isEmpty) {
      setState(() => _error = 'Please enter a resource title.');
      return;
    }
    if (url == null) {
      setState(
        () => _error = 'Please enter a valid https:// or Google Drive URL.',
      );
      return;
    }
    Navigator.pop(context, (type: _selectedType, title: title, url: url));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Share Google Drive Resource'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                decoration: const InputDecoration(
                  labelText: 'Resource Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'notes',
                    child: Text('Notes / Study Guide'),
                  ),
                  DropdownMenuItem(
                    value: 'video',
                    child: Text('Recorded Lecture Video (Drive)'),
                  ),
                  DropdownMenuItem(
                    value: 'photo',
                    child: Text('Photo / Diagram Image (Drive)'),
                  ),
                  DropdownMenuItem(
                    value: 'pdf',
                    child: Text('Large Course Material / PDF (Drive)'),
                  ),
                  DropdownMenuItem(
                    value: 'assignment',
                    child: Text('Assignment / Practice Sheet'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Title (e.g. Chapter 3 Notes PDF)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Google Drive / External Link',
                  hintText: 'https://drive.google.com/file/d/.../view',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: Colors.red.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Tip: Set Drive sharing to "Anyone with the link can view" so enrolled students can download directly.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Share Link'),
        ),
      ],
    );
  }
}
