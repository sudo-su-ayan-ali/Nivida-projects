import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/screens/admin/widgets/admin_dashboard_components.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

export 'widgets/admin_dashboard_components.dart' show AdminSection;

/// Redesigned multi-tab Org Admin Dashboard preserving all operational queue,
/// coordinator availability, and batch pause/reopen workflows.
class AdminScreen extends StatefulWidget {
  final NavigationStore app;

  const AdminScreen({super.key, required this.app});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  AdminSection _activeSection = AdminSection.overview;
  bool _sidebarCollapsed = false;
  bool _syncing = false;
  String _staffFilter = 'All';
  String _staffQuery = '';
  String _batchFilter = 'All';
  String _batchQuery = '';
  String _opsFilter = 'All';
  final ScrollController _scrollController = ScrollController();
  final Set<String> _pausedCourseIds = {};
  int _lastSyncedRevision = -1;
  final List<({String id, String title, String detail, String status})>
      _operationsQueue = [
    (
      id: 'op1',
      title: 'Approve Leave Request — Prof. Vikram Seth',
      detail: '2 days medical leave • Covers Thermodynamics Batch B',
      status: 'Pending',
    ),
    (
      id: 'op2',
      title: 'Batch Capacity Increase — Newtonian Mechanics',
      detail: 'Requested +30 seats for Evening Cohort',
      status: 'Pending',
    ),
    (
      id: 'op3',
      title: 'Verify Lab Material Upload — Organic Chemistry',
      detail: 'Uploaded by Dr. Meera Nair • 4 PDFs',
      status: 'Resolved',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _syncAdminData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _syncAdminData() async {
    if (mounted) setState(() => _syncing = true);
    final repo = PersistenceRepository();
    try {
      await repo.syncPlatformCourses();
      await repo.syncCoordinatorRecords();
      final remoteOps = await repo.fetchAdminOperationsQueue();
      if (!mounted) return;
      setState(() {
        _pausedCourseIds
          ..clear()
          ..addAll(PersistenceRepository.pausedCourseIds);
        if (remoteOps.isNotEmpty) {
          final byId = {for (final item in remoteOps) item.id: item};
          for (var i = 0; i < _operationsQueue.length; i++) {
            final updated = byId.remove(_operationsQueue[i].id);
            if (updated != null) {
              _operationsQueue[i] = updated;
            }
          }
          _operationsQueue.insertAll(0, byId.values);
        }
      });
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  void _selectSection(AdminSection section, {bool closeDrawer = false}) {
    setState(() => _activeSection = section);
    if (closeDrawer) Navigator.pop(context);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.emerald,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }

  void _resolveOperation(
    ({String id, String title, String detail, String status}) op,
  ) {
    final idx = _operationsQueue.indexWhere((item) => item.id == op.id);
    if (idx == -1) return;
    setState(() {
      _operationsQueue[idx] = (
        id: op.id,
        title: op.title,
        detail: op.detail,
        status: 'Resolved',
      );
    });
    PersistenceRepository().upsertAdminOperationItem(
      id: op.id,
      title: op.title,
      detail: op.detail,
      status: 'Resolved',
    );
    _showSnack('Resolved: ${op.title}');
  }

  void _toggleCoursePaused(Course course, bool isPaused) {
    setState(() {
      if (isPaused) {
        _pausedCourseIds.remove(course.id);
      } else {
        _pausedCourseIds.add(course.id);
      }
    });
    PersistenceRepository().setCoursePaused(course.id, !isPaused);
    _showSnack(
      isPaused
          ? 'Enrollment reopened for "${course.title}".'
          : 'Enrollment paused for "${course.title}".',
    );
  }

  void _updateCoordinatorStatus(Coordinator c, String next) {
    final idx = coordinators.indexWhere((x) => x.id == c.id);
    if (idx == -1) return;
    setState(() {
      coordinators[idx] = Coordinator(
        id: c.id,
        name: c.name,
        email: c.email,
        phone: c.phone,
        avatar: c.avatar,
        coursesCount: c.coursesCount,
        studentsCount: c.studentsCount,
        revenueFromCourses: c.revenueFromCourses,
        status: next,
        payoutStatus: c.payoutStatus,
        salaryAmount: c.salaryAmount,
        leavesTaken: c.leavesTaken,
        leavesTotal: c.leavesTotal,
        courseNames: c.courseNames,
        joinedOn: c.joinedOn,
      );
    });
    _showSnack('${c.name} marked as $next.');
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
        if (mounted) _syncAdminData();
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
              _activeSection.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            Text(
              'GreenField Institute · Org Admin',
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
            tooltip: 'Sync data',
            onPressed: _syncing ? null : _syncAdminData,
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
        selectedIndex: _activeSection.index,
        indicatorColor: AppTheme.lavender,
        onDestinationSelected: (idx) =>
            _selectSection(AdminSection.values[idx]),
        destinations: [
          for (final section in AdminSection.values)
            NavigationDestination(
              icon: Icon(section.icon),
              selectedIcon: Icon(section.activeIcon),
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
            child: switch (_activeSection) {
              AdminSection.overview => _buildOverviewSection(),
              AdminSection.staff => _buildStaffSection(),
              AdminSection.courses => _buildCoursesSection(),
              AdminSection.operations => _buildOperationsSection(),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopTopBar() {
    final pendingOps =
        _operationsQueue.where((op) => op.status == 'Pending').length;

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
            onTap: widget.app.goLanding,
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
              child: const Icon(
                Icons.home_rounded,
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
                  _activeSection.eyebrow,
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
                  _activeSection.subtitle,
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
          if (pendingOps > 0) ...[
            AdminPillBadge(
              label: '$pendingOps pending',
              color: AppTheme.amberFg,
              icon: Icons.pending_actions_rounded,
            ),
            const SizedBox(width: 10),
          ],
          OutlinedButton.icon(
            onPressed: _syncing ? null : _syncAdminData,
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
    final pendingOps =
        _operationsQueue.where((op) => op.status == 'Pending').length;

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
                  Icons.admin_panel_settings_rounded,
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
                        'ORG ADMIN',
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
                          'GF',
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
                            border: Border.all(color: AppTheme.navy, width: 1.8),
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
                          'GreenField Institute',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Operations Console',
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
              for (final section in AdminSection.values)
                _navItem(
                  section: section,
                  isMobile: isMobile,
                  compact: compact,
                  badgeText: switch (section) {
                    AdminSection.staff => '${coordinators.length}',
                    AdminSection.courses => '${courses.length}',
                    AdminSection.operations =>
                      pendingOps > 0 ? '$pendingOps' : null,
                    _ => null,
                  },
                  badgeColor: section == AdminSection.operations
                      ? AppTheme.amber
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
    required AdminSection section,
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
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: badgeColor,
                      ),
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
  // 1. Overview Tab
  // ============================================================

  Widget _buildOverviewSection() {
    final activeStaff = coordinators.where((c) => c.status == 'Active').length;
    final pausedCount = _pausedCourseIds.length;
    final activeCourses = courses.length - pausedCount;
    final pendingItems =
        _operationsQueue.where((op) => op.status == 'Pending').toList();
    final pendingOps = pendingItems.length;
    final resolvedOps = _operationsQueue.length - pendingOps;
    final totalStudents = courses.fold<int>(0, (sum, c) => sum + c.students);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AdminHeroBanner(
          activeStaff: activeStaff,
          totalStaff: coordinators.length,
          activeCourses: activeCourses,
          pausedCourses: pausedCount,
          pendingOps: pendingOps,
          resolvedOps: resolvedOps,
          onReviewQueue: () => _selectSection(AdminSection.operations),
          onManageBatches: () => _selectSection(AdminSection.courses),
        ),
        const SizedBox(height: 18),
        AdminKpiGrid(
          items: [
            (
              label: 'Active Coordinators',
              value: '$activeStaff / ${coordinators.length}',
              delta: 'Live',
              icon: Icons.people_alt_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Active Courses',
              value: '$activeCourses',
              delta: pausedCount == 0 ? 'All open' : '$pausedCount paused',
              icon: Icons.menu_book_rounded,
              color: AppTheme.emerald,
              positive: pausedCount == 0,
            ),
            (
              label: 'Enrolled Students',
              value: formatCompact(totalStudents),
              delta: '+6.4%',
              icon: Icons.school_rounded,
              color: AppTheme.amberFg,
              positive: true,
            ),
            (
              label: 'Pending Operations',
              value: '$pendingOps',
              delta: pendingOps == 0 ? 'Clear' : 'Action',
              icon: Icons.pending_actions_rounded,
              color: AppTheme.rose,
              positive: pendingOps == 0,
            ),
          ],
        ),
        const SizedBox(height: 24),
        LayoutBuilder(
          builder: (ctx, c) {
            final isWide = c.maxWidth >= 940;
            final leftColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminSectionHeader(
                  title: 'Pending Operational Approvals',
                  subtitle: 'Actionable requests requiring organization sign-off',
                  trailing: AdminPillBadge(
                    label: '$pendingOps open',
                    color: pendingOps > 0 ? AppTheme.amberFg : AppTheme.emerald,
                  ),
                ),
                const SizedBox(height: 12),
                if (pendingItems.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.ink.withAlpha(9)),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 32,
                          color: AppTheme.emerald,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'All operational tasks are resolved.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final op in pendingItems)
                    AdminOperationCard(
                      title: op.title,
                      detail: op.detail,
                      isPending: true,
                      onResolve: () => _resolveOperation(op),
                    ),
              ],
            );

            final rightColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AdminSectionHeader(
                  title: 'Organization Pulse',
                  subtitle: 'Live faculty & batch capacity breakdown',
                ),
                const SizedBox(height: 12),
                _buildOrganizationPulseCard(
                  activeStaff: activeStaff,
                  totalStaff: coordinators.length,
                  activeCourses: activeCourses,
                  pausedCourses: pausedCount,
                  totalCourses: courses.length,
                ),
                const SizedBox(height: 20),
                const AdminSectionHeader(
                  title: 'Staff Snapshot',
                  subtitle: 'Availability at a glance',
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.ink.withAlpha(9)),
                  ),
                  child: Column(
                    children: [
                      for (final coord in coordinators.take(4))
                        _staffMiniRow(coord),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: () => _selectSection(AdminSection.staff),
                          child: const Text('View Full Directory'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            if (!isWide) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  leftColumn,
                  const SizedBox(height: 22),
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

  Widget _buildOrganizationPulseCard({
    required int activeStaff,
    required int totalStaff,
    required int activeCourses,
    required int pausedCourses,
    required int totalCourses,
  }) {
    final staffPct =
        totalStaff == 0 ? 0 : ((activeStaff / totalStaff) * 100).round();
    final openPct =
        totalCourses == 0 ? 0 : ((activeCourses / totalCourses) * 100).round();
    final pausedPct =
        totalCourses == 0 ? 0 : ((pausedCourses / totalCourses) * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(9)),
      ),
      child: Column(
        children: [
          _pulseRow(
            icon: Icons.badge_outlined,
            label: 'Staff On Duty',
            value: '$activeStaff/$totalStaff',
            percent: staffPct,
            color: AppTheme.periwinkleDark,
          ),
          const SizedBox(height: 14),
          _pulseRow(
            icon: Icons.play_circle_outline_rounded,
            label: 'Enrollment Open',
            value: '$activeCourses',
            percent: openPct,
            color: AppTheme.emerald,
          ),
          const SizedBox(height: 14),
          _pulseRow(
            icon: Icons.pause_circle_outline_rounded,
            label: 'Paused Batches',
            value: '$pausedCourses',
            percent: pausedCourses == 0 ? 0 : pausedPct.clamp(6, 100),
            color: AppTheme.rose,
          ),
        ],
      ),
    );
  }

  Widget _pulseRow({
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
                fontSize: 14,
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

  Widget _staffMiniRow(Coordinator c) {
    final color = switch (c.status) {
      'Active' => AppTheme.emerald,
      'On Leave' => AppTheme.amberFg,
      'Suspended' => AppTheme.rose,
      _ => AppTheme.muted,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppTheme.lavender,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              c.avatar,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                Text(
                  '${c.coursesCount} courses',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          AdminPillBadge(label: c.status, color: color),
        ],
      ),
    );
  }

  // ============================================================
  // 2. Coordinators & Staff Tab
  // ============================================================

  Widget _buildStaffSection() {
    final activeCount = coordinators.where((c) => c.status == 'Active').length;
    final leaveCount = coordinators.where((c) => c.status == 'On Leave').length;
    final suspendedCount =
        coordinators.where((c) => c.status == 'Suspended').length;

    final filtered = coordinators.where((c) {
      if (_staffFilter != 'All' && c.status != _staffFilter) return false;
      final q = _staffQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Coordinators & Staff',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Monitor coordinator availability, leave balance, and operational assignments',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 18),
        AdminKpiGrid(
          items: [
            (
              label: 'Total Staff',
              value: '${coordinators.length}',
              delta: null,
              icon: Icons.groups_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Active',
              value: '$activeCount',
              delta: 'On duty',
              icon: Icons.check_circle_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'On Leave',
              value: '$leaveCount',
              delta: leaveCount > 0 ? 'Away' : null,
              icon: Icons.beach_access_rounded,
              color: AppTheme.amberFg,
              positive: leaveCount == 0,
            ),
            (
              label: 'Suspended',
              value: '$suspendedCount',
              delta: suspendedCount > 0 ? 'Review' : null,
              icon: Icons.block_rounded,
              color: AppTheme.rose,
              positive: suspendedCount == 0,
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
              AdminFilterChipStrip(
                options: const ['All', 'Active', 'On Leave', 'Suspended'],
                selected: _staffFilter,
                onSelected: (label) => setState(() => _staffFilter = label),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (val) => setState(() => _staffQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search staff by name or email...',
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
                'No staff members match the current filter.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppTheme.muted,
                ),
              ),
            ),
          )
        else
          for (final c in filtered)
            AdminStaffCard(
              coordinator: c,
              onStatusChanged: (next) => _updateCoordinatorStatus(c, next),
            ),
      ],
    );
  }

  // ============================================================
  // 3. Courses & Batches Tab
  // ============================================================

  Widget _buildCoursesSection() {
    final pausedCount = _pausedCourseIds.length;
    final openCount = courses.length - pausedCount;

    final filtered = courses.where((course) {
      final isPaused = _pausedCourseIds.contains(course.id);
      if (_batchFilter == 'Open' && isPaused) return false;
      if (_batchFilter == 'Paused' && !isPaused) return false;
      final q = _batchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return course.title.toLowerCase().contains(q) ||
          course.category.toLowerCase().contains(q) ||
          course.instructor.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Courses & Batches',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppTheme.ink,
            letterSpacing: -0.02,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Control batch enrollment status across organization courses',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 18),
        AdminKpiGrid(
          desktopColumns: 3,
          items: [
            (
              label: 'Total Batches',
              value: '${courses.length}',
              delta: null,
              icon: Icons.layers_rounded,
              color: AppTheme.periwinkleDark,
              positive: true,
            ),
            (
              label: 'Enrollment Open',
              value: '$openCount',
              delta: 'Active',
              icon: Icons.check_circle_rounded,
              color: AppTheme.emerald,
              positive: true,
            ),
            (
              label: 'Paused Batches',
              value: '$pausedCount',
              delta: pausedCount > 0 ? 'Hold' : 'None',
              icon: Icons.pause_circle_rounded,
              color: AppTheme.rose,
              positive: pausedCount == 0,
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
              AdminFilterChipStrip(
                options: const ['All', 'Open', 'Paused'],
                selected: _batchFilter,
                onSelected: (label) => setState(() => _batchFilter = label),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (val) => setState(() => _batchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search course or instructor...',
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
                'No courses match the current filter.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppTheme.muted,
                ),
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 820 ? 2 : 1;
              const spacing = 14.0;
              final cardW = (c.maxWidth - spacing * (cols - 1)) / cols;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final course in filtered)
                    SizedBox(
                      width: cardW,
                      child: AdminBatchCard(
                        course: course,
                        isPaused: _pausedCourseIds.contains(course.id),
                        onTogglePause: () => _toggleCoursePaused(
                          course,
                          _pausedCourseIds.contains(course.id),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  // ============================================================
  // 4. Operations Queue Tab
  // ============================================================

  Widget _buildOperationsSection() {
    final pendingCount =
        _operationsQueue.where((op) => op.status == 'Pending').length;
    final resolvedCount = _operationsQueue.length - pendingCount;

    final filtered = _operationsQueue.where((op) {
      if (_opsFilter == 'All') return true;
      return op.status == _opsFilter;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Operations Queue',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: AppTheme.ink,
                letterSpacing: -0.02,
              ),
            ),
            AdminPillBadge(
              label: '$pendingCount pending',
              color: pendingCount > 0 ? AppTheme.amberFg : AppTheme.emerald,
            ),
            AdminPillBadge(
              label: '$resolvedCount resolved',
              color: AppTheme.emerald,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Review leave requests, batch capacity updates, and content checks',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 16),
        AdminFilterChipStrip(
          options: const ['All', 'Pending', 'Resolved'],
          selected: _opsFilter,
          onSelected: (label) => setState(() => _opsFilter = label),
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
                'No items in this queue view.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppTheme.muted,
                ),
              ),
            ),
          )
        else
          for (final op in filtered)
            AdminOperationCard(
              title: op.title,
              detail: op.detail,
              isPending: op.status == 'Pending',
              onResolve: op.status == 'Pending'
                  ? () => _resolveOperation(op)
                  : null,
            ),
      ],
    );
  }
}
