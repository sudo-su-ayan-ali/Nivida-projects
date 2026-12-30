import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/screens/student/widgets/student_dashboard_components.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/platform_features_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';
import 'course_player_screen.dart';
import 'student_live_room_screen.dart';

typedef _DashboardSessionItem = ({
  String? id,
  String title,
  String subtitle,
  String courseId,
  bool isLive,
  bool isTest,
});

/// Redesigned multi-tab Student Dashboard preserving real-time course sync,
/// hybrid Server/Google Drive resources, interactive 3D labs, and live classes.
class StudentDashboard extends StatefulWidget {
  final NavigationStore navigation;
  final EnrollmentStore enrollments;
  final CourseSessionStore session;

  const StudentDashboard({
    super.key,
    required this.navigation,
    required this.enrollments,
    required this.session,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard>
    with WidgetsBindingObserver {
  StudentSection _activeSection = StudentSection.overview;
  bool _sidebarCollapsed = false;
  String _languageCode = 'en';

  String _courseQuery = '';
  String _courseCategoryFilter = 'All';
  String _labCourseFilter = 'All';
  String _resourceQuery = '';
  String _resourceFilter = 'All';
  String _sessionFilter = 'All';

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _courseSearchCtrl = TextEditingController();
  final TextEditingController _resourceSearchCtrl = TextEditingController();

  List<Map<String, dynamic>> _remoteWorkshops = [];
  List<({CourseMaterial material, String courseTitle, String courseCode})>
      _enrolledMaterials = [];
  List<Ai3dModel> _enrolled3dModels = [];
  int _lastSyncedRevision = -1;
  Timer? _autoSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshDashboardData();
    try {
      Supabase.instance.client;
      _autoSyncTimer = Timer.periodic(
        const Duration(seconds: 15),
        (_) => _refreshDashboardData(),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    _scrollController.dispose();
    _courseSearchCtrl.dispose();
    _resourceSearchCtrl.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDashboardData();
    }
  }

  Future<void> _refreshDashboardData() async {
    final repo = PersistenceRepository();
    await repo.syncPlatformCourses();
    await _loadRemoteWorkshops();
    try {
      await widget.enrollments.refreshEnrollments();
    } catch (_) {}
    final enrolledIds =
        widget.enrollments.enrolled.map((e) => e.courseId).toList();
    final mats = await repo.fetchEnrolledMaterials(enrolledIds);
    final models3d = await repo.fetchEnrolled3dModels(enrolledIds);
    if (mounted) {
      setState(() {
        _enrolledMaterials = mats;
        _enrolled3dModels = models3d;
      });
    }
  }

  Future<void> _loadRemoteWorkshops() async {
    try {
      final rows = await PlatformFeaturesRepository().fetchLiveWorkshops();
      if (mounted) {
        setState(() => _remoteWorkshops = rows);
      }
    } catch (_) {}
  }

  void _selectSection(StudentSection section) {
    if (_activeSection == section) return;
    setState(() => _activeSection = section);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  String _resolveCourseIdForWorkshop(String title, [String? explicitCourseId]) {
    if (explicitCourseId != null && explicitCourseId.trim().isNotEmpty) {
      return explicitCourseId.trim();
    }
    final lower = title.toLowerCase();
    if (lower.contains('chemistry') || lower.contains('organic')) return 'c2';
    if (lower.contains('biology')) return 'c3';
    if (lower.contains('algebra') || lower.contains('math')) return 'c4';
    if (lower.contains('optics')) return 'c2';
    return 'c1';
  }

  List<_DashboardSessionItem> get _upcomingSessions {
    final items = <_DashboardSessionItem>[];
    final seen = <String>{};

    for (final row in _remoteWorkshops) {
      final title = (row['title'] ?? '').toString();
      if (title.isEmpty || !seen.add(title.toLowerCase())) continue;
      final status = (row['status'] ?? '').toString().toLowerCase();
      if (status == 'completed' || status == 'draft') continue;
      final desc = (row['description'] ?? '').toString();
      final isLive = status == 'live' || desc.toUpperCase().contains('LIVE NOW');
      items.add((
        id: row['id']?.toString(),
        title: title,
        subtitle: desc.isNotEmpty ? desc : 'Live Workshop',
        courseId: _resolveCourseIdForWorkshop(
          title,
          (row['course_code'] ?? row['course_id'])?.toString(),
        ),
        isLive: isLive,
        isTest: false,
      ));
    }

    for (final w in liveWorkshops) {
      if (w.status != 'live' && w.status != 'upcoming') continue;
      if (!seen.add(w.title.toLowerCase())) continue;
      items.add((
        id: null,
        title: w.title,
        subtitle: '${w.scheduledOn} · ${w.duration}',
        courseId: _resolveCourseIdForWorkshop(w.title),
        isLive: w.status == 'live',
        isTest: false,
      ));
    }

    items.sort((a, b) => (b.isLive ? 1 : 0) - (a.isLive ? 1 : 0));
    items.add((
      id: null,
      title: 'Mechanics Mock Test — 60 Q',
      subtitle: 'Sep 10, 10:00 AM · 180 min',
      courseId: 'c1',
      isLive: false,
      isTest: true,
    ));
    return items;
  }

  Future<void> _handleJoinWorkshop(_DashboardSessionItem session) async {
    bool isAuthenticated = false;
    try {
      isAuthenticated = Supabase.instance.client.auth.currentUser != null;
    } catch (_) {}

    if (!widget.enrollments.isEnrolled(session.courseId)) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text('Payment required to join this live workshop.'),
              backgroundColor: AppTheme.coral,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
      widget.session.openCheckout(session.courseId);
      return;
    }

    if (isAuthenticated) {
      final access = await PlatformFeaturesRepository().joinLiveWorkshop(
        workshopId: session.id,
        title: session.title,
        courseCode: session.courseId,
      );
      if (!mounted) return;

      if (!access.allowed) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                access.error ??
                    'Verified payment required on server to join this workshop.',
              ),
              backgroundColor: AppTheme.rose,
              behavior: SnackBarBehavior.floating,
            ),
          );
        if (access.paymentRequired) {
          widget.session.openCheckout(session.courseId);
        }
        return;
      }

      _openStudentLiveRoomDialog(session.title, access.meetingUrl ?? '');
      return;
    }

    widget.session.openCoursePlayer(session.courseId);
  }

  Future<void> _openStudentLiveRoomDialog(String title, String meetingUrl) async {
    String studentId = 'student-local';
    try {
      studentId = Supabase.instance.client.auth.currentUser?.id ?? studentId;
    } catch (_) {}

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudentLiveRoomScreen(
          title: title,
          studentName: _studentDisplayName,
          studentId: studentId,
          meetingUrl: meetingUrl,
        ),
      ),
    );
    if (mounted) {
      _refreshDashboardData();
    }
  }

  List<({Resource resource, CourseMaterial? material})>
      get _combinedDashboardResources {
    final seen = <String>{};
    final out = <({Resource resource, CourseMaterial? material})>[];

    for (final item in _enrolledMaterials) {
      final m = item.material;
      if (!seen.add(m.id)) continue;
      final hasDrive =
          m.externalUrl != null && m.externalUrl!.trim().isNotEmpty;
      final hasServer =
          m.storagePath != null && m.storagePath!.trim().isNotEmpty;
      out.add((
        resource: Resource(
          id: m.id,
          title: m.title,
          type: m.type == 'video' ? 'recording' : m.type,
          size: m.size,
          uploadedOn: m.uploadedOn,
          module: hasDrive
              ? '${item.courseTitle} · Google Drive'
              : (hasServer ? '${item.courseTitle} · Server' : item.courseTitle),
          externalUrl: m.externalUrl,
          storagePath: m.storagePath,
          courseCode: item.courseCode,
        ),
        material: m,
      ));
    }

    for (final r in resources) {
      if (!seen.add(r.id)) continue;
      out.add((resource: r, material: null));
    }
    return out;
  }

  String get _studentDisplayName {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      final fullName = user?.userMetadata?['full_name'] as String?;
      if (fullName != null && fullName.trim().isNotEmpty) {
        return fullName.trim();
      }
      final email = user?.email;
      if (email != null && email.contains('@')) {
        return email.split('@').first;
      }
    } catch (_) {}
    return 'Student';
  }

  void _openAllCoursesSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.9,
        builder: (_, controller) => Column(
          children: [
            const SizedBox(height: 12),
            Text(
              'All Courses',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.all(20),
                itemCount: courses.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final c = courses[i];
                  final isEnrolled = widget.enrollments.isEnrolled(c.id);
                  return ListTile(
                    tileColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: Text(c.emoji, style: const TextStyle(fontSize: 26)),
                    title: Text(
                      c.title,
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${c.category} · ${c.lessons} lessons'),
                    trailing: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        if (isEnrolled) {
                          widget.session.openCoursePlayer(c.id);
                        } else {
                          widget.session.openCheckout(c.id);
                        }
                      },
                      child: Text(isEnrolled ? 'Open' : formatINR(c.price)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onLanguageSelected(String code) {
    setState(() => _languageCode = code);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Language switched to ${code.toUpperCase()}'),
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
        if (mounted) _refreshDashboardData();
      });
    }

    return ListenableBuilder(
      listenable: widget.session,
      builder: (context, _) {
        if (widget.session.activeCourseId != null) {
          return CoursePlayerScreen(
            app: widget.navigation,
            app2: widget.session,
            app3: widget.enrollments,
          );
        }

        final liveSessions = _upcomingSessions.where((s) => s.isLive).toList();
        final enrolled = widget.enrollments.enrolled;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < AppBreakpoints.tablet;
            if (isMobile) {
              return Scaffold(
                backgroundColor: AppTheme.cream,
                drawer: Drawer(
                  backgroundColor: AppTheme.navy,
                  child: SafeArea(
                    child: _buildSidebarContent(
                      isMobile: true,
                      enrolledCount: enrolled.length,
                      liveCount: liveSessions.length,
                    ),
                  ),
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
                        'My Learning',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        'Welcome back, $_studentDisplayName 👋',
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
                    BhashiniSwitcher(
                      activeCode: _languageCode,
                      onChanged: _onLanguageSelected,
                      compact: true,
                    ),
                    const SizedBox(width: 6),
                    const NotificationBell(),
                    const SizedBox(width: 8),
                  ],
                ),
                body: SafeArea(
                  child: _buildMainScrollBody(
                    isMobile: true,
                    liveSessions: liveSessions,
                    enrolled: enrolled,
                  ),
                ),
                bottomNavigationBar: NavigationBar(
                  backgroundColor: Colors.white,
                  elevation: 0,
                  selectedIndex: _activeSection.index,
                  indicatorColor: AppTheme.lavender,
                  onDestinationSelected: (idx) =>
                      _selectSection(StudentSection.values[idx]),
                  destinations: [
                    for (final section in StudentSection.values)
                      NavigationDestination(
                        icon: Icon(section.icon),
                        selectedIcon: Icon(section.activeIcon),
                        label: section.mobileLabel,
                      ),
                  ],
                ),
              );
            }

            return Scaffold(
              backgroundColor: AppTheme.cream,
              body: SafeArea(
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: _sidebarCollapsed ? 76 : 252,
                      color: AppTheme.navy,
                      child: SafeArea(
                        right: false,
                        child: _buildSidebarContent(
                          isMobile: false,
                          enrolledCount: enrolled.length,
                          liveCount: liveSessions.length,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          _buildDesktopTopBar(),
                          Expanded(
                            child: _buildMainScrollBody(
                              isMobile: false,
                              liveSessions: liveSessions,
                              enrolled: enrolled,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSidebarContent({
    required bool isMobile,
    required int enrolledCount,
    required int liveCount,
  }) {
    final compact = _sidebarCollapsed && !isMobile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.periwinkle.withAlpha(32),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.school_rounded,
                  color: AppTheme.periwinkle,
                  size: 20,
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: 10),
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
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        _studentDisplayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: Colors.white.withAlpha(140),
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
                      padding: const EdgeInsets.all(4),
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
        Divider(color: Colors.white.withAlpha(14), height: 1),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            children: [
              for (final section in StudentSection.values)
                _buildSidebarItem(
                  section: section,
                  compact: compact,
                  isMobile: isMobile,
                  badgeCount: switch (section) {
                    StudentSection.courses => enrolledCount,
                    StudentSection.lab3d => _enrolled3dModels.length,
                    StudentSection.sessions => liveCount,
                    _ => 0,
                  },
                ),
            ],
          ),
        ),
        const Spacer(),
        if (compact)
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 10),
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
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.navyLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withAlpha(15)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: AppTheme.amber,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '14-Day Streak',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '$enrolledCount enrolled · ${_enrolledMaterials.length} synced files',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: InkWell(
            onTap: widget.navigation.goLanding,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 0 : 14,
                vertical: 11,
              ),
              decoration: BoxDecoration(
                color: Colors.red.withAlpha(22),
                borderRadius: BorderRadius.circular(12),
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
                    const SizedBox(width: 10),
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

  Widget _buildSidebarItem({
    required StudentSection section,
    required bool compact,
    required bool isMobile,
    required int badgeCount,
  }) {
    final active = _activeSection == section;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        onTap: () {
          _selectSection(section);
          if (isMobile) Navigator.pop(context);
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 0 : 14,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: active ? AppTheme.periwinkle.withAlpha(28) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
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
                    : Colors.white.withAlpha(140),
              ),
              if (!compact) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    section.label,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? Colors.white : Colors.white.withAlpha(175),
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: section == StudentSection.sessions
                          ? AppTheme.rose
                          : AppTheme.periwinkle.withAlpha(38),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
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

  Widget _buildDesktopTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.cream,
        border: Border(bottom: BorderSide(color: AppTheme.ink.withAlpha(10))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Learning · ${_activeSection.label}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                    letterSpacing: -0.02,
                  ),
                ),
                Text(
                  'Welcome back, $_studentDisplayName 👋 · ${_activeSection.subtitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Sync courses & materials',
            onPressed: _refreshDashboardData,
            icon: const Icon(Icons.sync_rounded, size: 20),
            color: AppTheme.inkSoft,
          ),
          const SizedBox(width: 4),
          BhashiniSwitcher(
            activeCode: _languageCode,
            onChanged: _onLanguageSelected,
            compact: true,
          ),
          const SizedBox(width: 8),
          const NotificationBell(),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: widget.navigation.goLanding,
            icon: const Icon(
              Icons.logout_rounded,
              size: 16,
              color: Colors.redAccent,
            ),
            label: Text(
              'Logout',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.redAccent,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.redAccent.withAlpha(80)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainTabPillBar() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.ink.withAlpha(10)),
      ),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final section in StudentSection.values)
            InkWell(
              onTap: () => _selectSection(section),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: _activeSection == section
                      ? AppTheme.navy
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _activeSection == section
                          ? section.activeIcon
                          : section.icon,
                      size: 16,
                      color: _activeSection == section
                          ? AppTheme.periwinkle
                          : AppTheme.inkSoft,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      section.label,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _activeSection == section
                            ? Colors.white
                            : AppTheme.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _framedSliver(Widget child, {EdgeInsetsGeometry? padding}) {
    return SliverToBoxAdapter(
      child: MaxWidthBox(
        maxWidth: AppBreakpoints.dashboardMax,
        horizontalPadding: 20,
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: child,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String subtitle, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                    letterSpacing: -0.01,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.coral,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMainScrollBody({
    required bool isMobile,
    required List<_DashboardSessionItem> liveSessions,
    required List<EnrolledCourse> enrolled,
  }) {
    final slivers = <Widget>[
      if (!isMobile)
        _framedSliver(
          _buildMainTabPillBar(),
          padding: const EdgeInsets.only(top: 16, bottom: 4),
        ),
      ...switch (_activeSection) {
        StudentSection.overview => _buildOverviewSlivers(
            enrolled: enrolled,
            liveSessions: liveSessions,
          ),
        StudentSection.courses => _buildCoursesTabSlivers(enrolled: enrolled),
        StudentSection.lab3d => _build3dLabTabSlivers(),
        StudentSection.resources => _buildResourcesTabSlivers(),
        StudentSection.sessions => _buildSessionsTabSlivers(),
      },
      const SliverToBoxAdapter(child: SizedBox(height: 28)),
    ];

    return CustomScrollView(
      controller: _scrollController,
      slivers: slivers,
    );
  }

  List<Widget> _buildOverviewSlivers({
    required List<EnrolledCourse> enrolled,
    required List<_DashboardSessionItem> liveSessions,
  }) {
    final continueCourse =
        enrolled.isNotEmpty ? findCourse(enrolled.first.courseId) : null;
    final continueProgress = continueCourse != null
        ? (widget.enrollments.getEnrolled(continueCourse.id)?.progress ?? 0)
        : 0;
    final recommendedCourses = courses
        .where((c) => !widget.enrollments.isEnrolled(c.id))
        .take(6)
        .toList();
    final combinedResources = _combinedDashboardResources;
    final avgProgress = enrolled.isEmpty
        ? 0
        : (enrolled.fold<int>(0, (sum, e) => sum + e.progress) /
                enrolled.length)
            .round();

    return [
      _framedSliver(
        StudentHeroBanner(
          continueCourse: continueCourse,
          continueProgress: continueProgress,
          enrolledCount: enrolled.length,
          model3dCount: _enrolled3dModels.length,
          onResume: continueCourse != null
              ? () => widget.session.openCoursePlayer(continueCourse.id)
              : _openAllCoursesSheet,
          onBrowseCatalog: _openAllCoursesSheet,
          onOpen3dLab: _enrolled3dModels.isNotEmpty
              ? () => _selectSection(StudentSection.lab3d)
              : () => _selectSection(StudentSection.courses),
        ),
        padding: const EdgeInsets.only(top: 14, bottom: 12),
      ),
      if (liveSessions.isNotEmpty)
        _framedSliver(
          ListenableBuilder(
            listenable: widget.enrollments,
            builder: (ctx, _) {
              final active = liveSessions.first;
              final isPaid = widget.enrollments.isEnrolled(active.courseId);
              return StudentLiveSpotlightBanner(
                title: active.title,
                subtitle: active.subtitle,
                isPaid: isPaid,
                onAction: () => isPaid
                    ? _handleJoinWorkshop(active)
                    : widget.session.openCheckout(active.courseId),
              );
            },
          ),
          padding: const EdgeInsets.only(bottom: 14),
        ),
      _framedSliver(
        StudentKpiGrid(
          activeCoursesCount: enrolled.length,
          resourcesCount: combinedResources.length,
          models3dCount: _enrolled3dModels.length,
          avgProgress: avgProgress,
        ),
        padding: const EdgeInsets.only(bottom: 4),
      ),
      _framedSliver(
        _buildSectionHeader(
          'Continue Learning',
          'Pick up where you left off',
          actionLabel: 'Manage courses',
          onAction: () => _selectSection(StudentSection.courses),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.only(bottom: 8),
        sliver: SliverList.separated(
          itemCount: enrolled.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (ctx, i) {
            final item = enrolled[i];
            final course = findCourse(item.courseId);
            if (course == null) return const SizedBox.shrink();
            final modelsForCourse = _enrolled3dModels
                .where((m) => m.courseCode == course.id)
                .toList();
            return MaxWidthBox(
              maxWidth: AppBreakpoints.dashboardMax,
              horizontalPadding: 20,
              child: StudentEnrolledCourseCard(
                course: course,
                progress: item.progress,
                lastAccessed: item.lastAccessed,
                model3dCount: modelsForCourse.length,
                onOpenPlayer: () => widget.session.openCoursePlayer(course.id),
                onOpen3d: modelsForCourse.isNotEmpty
                    ? () => widget.session.openCoursePlayer(
                          course.id,
                          model3dId: modelsForCourse.first.id,
                        )
                    : null,
              ),
            );
          },
        ),
      ),
      if (_enrolled3dModels.isNotEmpty) ...[
        _framedSliver(
          _buildSectionHeader(
            'Interactive 3D Lab',
            'Step-by-step 3D diagrams published for your courses',
            actionLabel: 'All 3D models',
            onAction: () => _selectSection(StudentSection.lab3d),
          ),
        ),
        _framedSliver(
          SizedBox(
            height: 172,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _enrolled3dModels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (ctx, i) {
                final model = _enrolled3dModels[i];
                return Student3dModelCard(
                  model: model,
                  width: 292,
                  onInteract: () => widget.session.openCoursePlayer(
                    model.courseCode,
                    model3dId: model.id,
                  ),
                );
              },
            ),
          ),
          padding: const EdgeInsets.only(bottom: 4),
        ),
      ],
      _framedSliver(
        _buildSectionHeader(
          'Recommended for You',
          'Based on your activity',
          actionLabel: 'See all',
          onAction: _openAllCoursesSheet,
        ),
      ),
      _framedSliver(
        SizedBox(
          height: 236,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: recommendedCourses.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (ctx, i) {
              final course = recommendedCourses[i];
              return StudentRecommendedCourseCard(
                course: course,
                width: 214,
                onOpenCheckout: () => widget.session.openCheckout(course.id),
              );
            },
          ),
        ),
        padding: const EdgeInsets.only(bottom: 4),
      ),
      _framedSliver(
        _buildSectionHeader(
          'Resource Library',
          'Server docs, Google Drive videos/photos & question papers',
          actionLabel: 'Filter library',
          onAction: () => _selectSection(StudentSection.resources),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.only(bottom: 8),
        sliver: SliverList.separated(
          itemCount: combinedResources.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (ctx, i) => MaxWidthBox(
            maxWidth: AppBreakpoints.dashboardMax,
            horizontalPadding: 20,
            child: StudentResourceCard(
              resource: combinedResources[i].resource,
              material: combinedResources[i].material,
            ),
          ),
        ),
      ),
      _framedSliver(
        _buildSectionHeader(
          'Upcoming Sessions',
          'Live workshops & tests',
          actionLabel: 'Schedule view',
          onAction: () => _selectSection(StudentSection.sessions),
        ),
      ),
      _framedSliver(
        ListenableBuilder(
          listenable: widget.enrollments,
          builder: (ctx, _) {
            final sessions = _upcomingSessions;
            return Column(
              children: [
                for (var i = 0; i < sessions.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  StudentSessionCard(
                    title: sessions[i].title,
                    subtitle: sessions[i].subtitle,
                    isLive: sessions[i].isLive,
                    isTest: sessions[i].isTest,
                    isPaid: widget.enrollments.isEnrolled(sessions[i].courseId),
                    onJoinLive: () => _handleJoinWorkshop(sessions[i]),
                    onPayToJoin: () =>
                        widget.session.openCheckout(sessions[i].courseId),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _buildCoursesTabSlivers({required List<EnrolledCourse> enrolled}) {
    final categories = <String>{
      'All',
      for (final c in courses) c.category,
    }.toList();
    final q = _courseQuery.trim().toLowerCase();

    bool matches(Course c) {
      final catOk =
          _courseCategoryFilter == 'All' || c.category == _courseCategoryFilter;
      final qOk = q.isEmpty ||
          c.title.toLowerCase().contains(q) ||
          c.category.toLowerCase().contains(q) ||
          c.instructor.toLowerCase().contains(q);
      return catOk && qOk;
    }

    final filteredEnrolled = enrolled
        .map((e) => (enrollment: e, course: findCourse(e.courseId)))
        .where((pair) => pair.course != null && matches(pair.course!))
        .toList();

    final catalogCourses = courses
        .where((c) => !widget.enrollments.isEnrolled(c.id) && matches(c))
        .toList();

    return [
      _framedSliver(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _courseSearchCtrl,
              onChanged: (v) => setState(() => _courseQuery = v),
              decoration: InputDecoration(
                hintText: 'Search courses by title, subject, or instructor...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _courseQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _courseSearchCtrl.clear();
                          setState(() => _courseQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            StudentFilterChipStrip(
              options: categories,
              selected: _courseCategoryFilter,
              onSelected: (v) => setState(() => _courseCategoryFilter = v),
            ),
          ],
        ),
        padding: const EdgeInsets.only(top: 16, bottom: 4),
      ),
      _framedSliver(
        _buildSectionHeader(
          'Your Enrolled Courses (${filteredEnrolled.length})',
          'Resume lessons or open published 3D simulations',
        ),
      ),
      _framedSliver(
        filteredEnrolled.isEmpty
            ? _buildEmptyStateCard(
                icon: Icons.menu_book_outlined,
                title: 'No matching enrolled courses',
                subtitle: 'Clear filters to view all your active enrollments.',
              )
            : Column(
                children: [
                  for (var i = 0; i < filteredEnrolled.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    Builder(
                      builder: (_) {
                        final course = filteredEnrolled[i].course!;
                        final item = filteredEnrolled[i].enrollment;
                        final models = _enrolled3dModels
                            .where((m) => m.courseCode == course.id)
                            .toList();
                        return StudentEnrolledCourseCard(
                          course: course,
                          progress: item.progress,
                          lastAccessed: item.lastAccessed,
                          model3dCount: models.length,
                          onOpenPlayer: () =>
                              widget.session.openCoursePlayer(course.id),
                          onOpen3d: models.isNotEmpty
                              ? () => widget.session.openCoursePlayer(
                                    course.id,
                                    model3dId: models.first.id,
                                  )
                              : null,
                        );
                      },
                    ),
                  ],
                ],
              ),
      ),
      _framedSliver(
        _buildSectionHeader(
          'Explore Catalog (${catalogCourses.length})',
          'Enroll to unlock lessons, live classes & study materials',
          actionLabel: 'All Courses',
          onAction: _openAllCoursesSheet,
        ),
      ),
      _framedSliver(
        LayoutBuilder(
          builder: (ctx, constraints) {
            final cols = constraints.maxWidth >= 820
                ? 3
                : (constraints.maxWidth >= 520 ? 2 : 1);
            const spacing = 12.0;
            final width = (constraints.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final course in catalogCourses)
                  StudentRecommendedCourseCard(
                    course: course,
                    width: width,
                    onOpenCheckout: () =>
                        widget.session.openCheckout(course.id),
                  ),
              ],
            );
          },
        ),
      ),
    ];
  }

  List<Widget> _build3dLabTabSlivers() {
    final courseOptions = <String>{
      'All',
      for (final m in _enrolled3dModels)
        findCourse(m.courseCode)?.title ?? m.courseCode.toUpperCase(),
    }.toList();

    final filtered = _enrolled3dModels.where((m) {
      if (_labCourseFilter == 'All') return true;
      final label = findCourse(m.courseCode)?.title ?? m.courseCode.toUpperCase();
      return label == _labCourseFilter;
    }).toList();

    return [
      _framedSliver(
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.navy, Color(0xFF1E1B4B)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.periwinkle.withAlpha(35),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.view_in_ar_rounded,
                  color: AppTheme.periwinkle,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Interactive 3D Lab (${_enrolled3dModels.length})',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Rotate 3D models, adjust parameters, and learn topics step by step.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        padding: const EdgeInsets.only(top: 16, bottom: 12),
      ),
      if (courseOptions.length > 1)
        _framedSliver(
          StudentFilterChipStrip(
            options: courseOptions,
            selected: _labCourseFilter,
            onSelected: (v) => setState(() => _labCourseFilter = v),
          ),
          padding: const EdgeInsets.only(bottom: 14),
        ),
      _framedSliver(
        filtered.isEmpty
            ? _buildEmptyStateCard(
                icon: Icons.view_in_ar_outlined,
                title: 'No 3D Models Published Yet',
                subtitle:
                    'When your coordinator publishes an AI 3D diagram for your enrolled courses, it will appear here automatically.',
              )
            : LayoutBuilder(
                builder: (ctx, constraints) {
                  final cols = constraints.maxWidth >= 700 ? 2 : 1;
                  const spacing = 14.0;
                  final width =
                      (constraints.maxWidth - spacing * (cols - 1)) / cols;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final model in filtered)
                        Student3dModelCard(
                          model: model,
                          width: width,
                          expandedSummary: true,
                          onInteract: () => widget.session.openCoursePlayer(
                            model.courseCode,
                            model3dId: model.id,
                          ),
                        ),
                    ],
                  );
                },
              ),
      ),
    ];
  }

  List<Widget> _buildResourcesTabSlivers() {
    const filterOptions = [
      'All',
      'Server Docs',
      'Google Drive',
      'Notes & PDFs',
      'Question Papers',
    ];
    final q = _resourceQuery.trim().toLowerCase();
    final filtered = _combinedDashboardResources.where((item) {
      final r = item.resource;
      final isDrive =
          r.externalUrl != null && r.externalUrl!.trim().isNotEmpty;
      final isServer =
          r.storagePath != null && r.storagePath!.trim().isNotEmpty;
      final filterOk = switch (_resourceFilter) {
        'Server Docs' => isServer,
        'Google Drive' => isDrive,
        'Notes & PDFs' => r.type == 'pdf' || r.type == 'notes',
        'Question Papers' => r.type == 'test' || r.type == 'assignment',
        _ => true,
      };
      final qOk = q.isEmpty ||
          r.title.toLowerCase().contains(q) ||
          r.module.toLowerCase().contains(q);
      return filterOk && qOk;
    }).toList();

    return [
      _framedSliver(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.skyBg.withAlpha(110),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.periwinkle.withAlpha(90)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_done_outlined,
                    size: 19,
                    color: AppTheme.periwinkleDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Small study docs (<= 10 MB) download straight from server storage; videos, photos, and large packs open via Google Drive.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _resourceSearchCtrl,
              onChanged: (v) => setState(() => _resourceQuery = v),
              decoration: InputDecoration(
                hintText: 'Search notes, PDFs, Google Drive videos, question papers...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _resourceQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _resourceSearchCtrl.clear();
                          setState(() => _resourceQuery = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            StudentFilterChipStrip(
              options: filterOptions,
              selected: _resourceFilter,
              onSelected: (v) => setState(() => _resourceFilter = v),
            ),
          ],
        ),
        padding: const EdgeInsets.only(top: 16, bottom: 14),
      ),
      if (filtered.isEmpty)
        _framedSliver(
          _buildEmptyStateCard(
            icon: Icons.folder_open_rounded,
            title: 'No matching resources',
            subtitle: 'Try another filter or search term.',
          ),
        )
      else
        SliverList.separated(
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (ctx, i) => MaxWidthBox(
            maxWidth: AppBreakpoints.dashboardMax,
            horizontalPadding: 20,
            child: StudentResourceCard(
              resource: filtered[i].resource,
              material: filtered[i].material,
            ),
          ),
        ),
    ];
  }

  List<Widget> _buildSessionsTabSlivers() {
    const filterOptions = ['All', 'Live Now', 'Workshops & Tests'];
    final sessions = _upcomingSessions.where((s) {
      return switch (_sessionFilter) {
        'Live Now' => s.isLive,
        'Workshops & Tests' => !s.isLive,
        _ => true,
      };
    }).toList();

    return [
      _framedSliver(
        StudentFilterChipStrip(
          options: filterOptions,
          selected: _sessionFilter,
          onSelected: (v) => setState(() => _sessionFilter = v),
        ),
        padding: const EdgeInsets.only(top: 16, bottom: 14),
      ),
      _framedSliver(
        sessions.isEmpty
            ? _buildEmptyStateCard(
                icon: Icons.event_busy_rounded,
                title: 'No sessions in this filter',
                subtitle: 'Switch to All to see live classes and mock tests.',
              )
            : ListenableBuilder(
                listenable: widget.enrollments,
                builder: (ctx, _) => Column(
                  children: [
                    for (var i = 0; i < sessions.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      StudentSessionCard(
                        title: sessions[i].title,
                        subtitle: sessions[i].subtitle,
                        isLive: sessions[i].isLive,
                        isTest: sessions[i].isTest,
                        isPaid:
                            widget.enrollments.isEnrolled(sessions[i].courseId),
                        onJoinLive: () => _handleJoinWorkshop(sessions[i]),
                        onPayToJoin: () =>
                            widget.session.openCheckout(sessions[i].courseId),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    ];
  }

  Widget _buildEmptyStateCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.ink.withAlpha(10)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36, color: AppTheme.muted),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}
