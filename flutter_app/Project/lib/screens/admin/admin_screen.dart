import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

enum AdminSection { overview, staff, courses, operations }

class AdminScreen extends StatefulWidget {
  final NavigationStore app;

  const AdminScreen({super.key, required this.app});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  AdminSection _activeSection = AdminSection.overview;
  bool _sidebarCollapsed = false;
  String _staffFilter = 'All';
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

  Future<void> _syncAdminData() async {
    final repo = PersistenceRepository();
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
  }

  String get _sectionTitle {
    switch (_activeSection) {
      case AdminSection.overview:
        return 'Admin Operations';
      case AdminSection.staff:
        return 'Coordinators & Staff';
      case AdminSection.courses:
        return 'Courses & Batches';
      case AdminSection.operations:
        return 'Operations Queue';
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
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

    final isMobile = MediaQuery.of(context).size.width < AppBreakpoints.tablet;
    if (isMobile) {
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
          title: Text(
            _sectionTitle,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          actions: const [
            NotificationBell(),
            SizedBox(width: 12),
          ],
        ),
        body: SafeArea(child: _buildContentArea()),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SafeArea(
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: _sidebarCollapsed ? 72 : 250,
              color: AppTheme.navy,
              child: SafeArea(
                right: false,
                child: _buildSidebarContent(isMobile: false),
              ),
            ),
            Expanded(child: _buildContentArea()),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarContent({required bool isMobile}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.periwinkle.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: AppTheme.periwinkle,
                  size: 20,
                ),
              ),
              if (!_sidebarCollapsed || isMobile) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Org Admin',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'GreenField Institute',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: Colors.white.withAlpha(120),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (!isMobile && !_sidebarCollapsed)
                InkWell(
                  onTap: () => setState(() => _sidebarCollapsed = true),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.chevron_left_rounded,
                      color: Colors.white.withAlpha(120),
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Divider(color: Colors.white.withAlpha(10), height: 1),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              _navItem(
                Icons.dashboard_rounded,
                'Overview',
                AdminSection.overview,
                isMobile,
              ),
              _navItem(
                Icons.people_alt_rounded,
                'Coordinators & Staff',
                AdminSection.staff,
                isMobile,
              ),
              _navItem(
                Icons.menu_book_rounded,
                'Courses & Batches',
                AdminSection.courses,
                isMobile,
              ),
              _navItem(
                Icons.checklist_rounded,
                'Operations',
                AdminSection.operations,
                isMobile,
              ),
            ],
          ),
        ),
        const Spacer(),
        if (!isMobile && _sidebarCollapsed)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 8),
            child: InkWell(
              onTap: () => setState(() => _sidebarCollapsed = false),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(8),
                  borderRadius: BorderRadius.circular(8),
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
        Padding(
          padding: const EdgeInsets.all(16),
          child: InkWell(
            onTap: widget.app.goLanding,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: _sidebarCollapsed && !isMobile ? 0 : 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: _sidebarCollapsed && !isMobile
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  if (!_sidebarCollapsed || isMobile) ...[
                    const SizedBox(width: 12),
                    Text(
                      'Logout',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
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

  Widget _navItem(
    IconData icon,
    String label,
    AdminSection section,
    bool isMobile,
  ) {
    final active = _activeSection == section;
    return GestureDetector(
      onTap: () {
        setState(() => _activeSection = section);
        if (isMobile) Navigator.pop(context);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: EdgeInsets.symmetric(
          horizontal: _sidebarCollapsed && !isMobile ? 0 : 14,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: active ? Colors.white.withAlpha(12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: _sidebarCollapsed && !isMobile
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 18,
              color: active ? AppTheme.periwinkle : Colors.white.withAlpha(140),
            ),
            if (!_sidebarCollapsed || isMobile) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? Colors.white : Colors.white.withAlpha(160),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildContentArea() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(
        MediaQuery.of(context).size.width < AppBreakpoints.tablet ? 16 : 28,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: switch (_activeSection) {
            AdminSection.overview => _buildOverviewSection(),
            AdminSection.staff => _buildStaffSection(),
            AdminSection.courses => _buildCoursesSection(),
            AdminSection.operations => _buildOperationsSection(),
          },
        ),
      ),
    );
  }

  Widget _buildOverviewSection() {
    final activeStaff = coordinators.where((c) => c.status == 'Active').length;
    final pendingOps =
        _operationsQueue.where((op) => op.status == 'Pending').length;
    final totalStudents = courses.fold<int>(0, (sum, c) => sum + c.students);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Admin Operations Overview',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Day-to-day organization operations, staff status, and batch management',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, c) {
            final cols = c.maxWidth > 760 ? 4 : 2;
            const gap = 14.0;
            final cardW = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(
                  width: cardW,
                  child: _kpiCard(
                    'Active Coordinators',
                    '$activeStaff / ${coordinators.length}',
                    Icons.people_alt_rounded,
                    AppTheme.periwinkleDark,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _kpiCard(
                    'Active Courses',
                    '${courses.length - _pausedCourseIds.length}',
                    Icons.menu_book_rounded,
                    AppTheme.emerald,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _kpiCard(
                    'Enrolled Students',
                    formatCompact(totalStudents),
                    Icons.school_rounded,
                    AppTheme.amber,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _kpiCard(
                    'Pending Operations',
                    '$pendingOps',
                    Icons.pending_actions_rounded,
                    AppTheme.rose,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.ink.withAlpha(8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pending Operational Approvals',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 12),
              ..._operationsQueue
                  .where((op) => op.status == 'Pending')
                  .map(_operationRow),
              if (pendingOps == 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'All operational tasks are resolved.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      color: AppTheme.muted,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withAlpha(18),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffSection() {
    final filtered = _staffFilter == 'All'
        ? coordinators
        : coordinators.where((c) => c.status == _staffFilter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Coordinators & Staff',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Monitor coordinator availability and operational assignments',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['All', 'Active', 'On Leave', 'Suspended'].map((label) {
            final active = _staffFilter == label;
            return ChoiceChip(
              label: Text(label),
              selected: active,
              onSelected: (_) => setState(() => _staffFilter = label),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        ...filtered.map(
          (c) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.ink.withAlpha(8)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.periwinkle.withAlpha(30),
                  child: Text(
                    c.avatar,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        '${c.email} • ${c.coursesCount} courses • ${c.studentsCount} students',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                DropdownButton<String>(
                  value: c.status,
                  underline: const SizedBox.shrink(),
                  items: ['Active', 'On Leave', 'Suspended']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (next) {
                    if (next == null) return;
                    final idx = coordinators.indexWhere((x) => x.id == c.id);
                    if (idx != -1) {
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
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCoursesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Courses & Batches',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Control batch enrollment status across organization courses',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        ...courses.map((course) {
          final isPaused = _pausedCourseIds.contains(course.id);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.ink.withAlpha(8)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${course.category} • ${course.instructor} • ${course.students} students',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () {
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
                  },
                  child: Text(isPaused ? 'Reopen Enrollment' : 'Pause Batch'),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildOperationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Operations Queue',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Review leave requests, batch capacity updates, and content checks',
          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.ink.withAlpha(8)),
          ),
          child: Column(
            children: _operationsQueue.map(_operationRow).toList(),
          ),
        ),
      ],
    );
  }

  Widget _operationRow(
    ({String id, String title, String detail, String status}) op,
  ) {
    final isPending = op.status == 'Pending';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(
            isPending
                ? Icons.pending_actions_rounded
                : Icons.check_circle_rounded,
            color: isPending ? AppTheme.amber : AppTheme.emerald,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  op.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                Text(
                  op.detail,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          if (isPending)
            ElevatedButton(
              onPressed: () {
                final idx =
                    _operationsQueue.indexWhere((item) => item.id == op.id);
                if (idx != -1) {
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
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.navy),
              child: const Text('Resolve'),
            )
          else
            Text(
              'Resolved',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.emerald,
              ),
            ),
        ],
      ),
    );
  }
}
