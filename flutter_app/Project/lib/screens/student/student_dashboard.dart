import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/mock_data.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/platform_features_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/state/navigation_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';
import 'course_player_screen.dart';
import 'student_live_room_screen.dart';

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
  String _languageCode = 'en';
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

  List<({String? id, String title, String subtitle, String courseId, bool isLive, bool isTest})>
      get _upcomingSessions {
    final items = <({
      String? id,
      String title,
      String subtitle,
      String courseId,
      bool isLive,
      bool isTest,
    })>[];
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

  Future<void> _handleJoinWorkshop(({
    String? id,
    String title,
    String subtitle,
    String courseId,
    bool isLive,
    bool isTest,
  }) session) async {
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

  @override
  Widget build(BuildContext context) {
    if (widget.session.activeCourseId != null) {
      return CoursePlayerScreen(
        app: widget.navigation,
        app2: widget.session,
        app3: widget.enrollments,
      );
    }

    RealtimeSyncService? realtime;
    try {
      realtime = context.watch<RealtimeSyncService?>();
    } catch (_) {}
    if (realtime != null && realtime.revision != _lastSyncedRevision) {
      _lastSyncedRevision = realtime.revision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _refreshDashboardData();
        }
      });
    }

    final liveSessions = _upcomingSessions.where((s) => s.isLive).toList();
    final enrolled = widget.enrollments.enrolled;
    final continueCourse =
        enrolled.isNotEmpty ? findCourse(enrolled.first.courseId) : null;
    final recommendedCourses = courses
        .where((c) => !widget.enrollments.isEnrolled(c.id))
        .take(6)
        .toList();

    return Scaffold(
      body: Container(
        color: AppTheme.cream,
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SliverToBoxAppBar(
                  navigation: widget.navigation,
                  title: 'My Learning',
                  subtitle: 'Welcome back, $_studentDisplayName 👋',
                  languageCode: _languageCode,
                  onLanguageChanged: (code) {
                    setState(() => _languageCode = code);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Language switched to ${code.toUpperCase()}'),
                      ),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(child: _buildGreeting(continueCourse)),
              if (liveSessions.isNotEmpty)
                SliverToBoxAdapter(
                  child: ListenableBuilder(
                    listenable: widget.enrollments,
                    builder: (ctx, _) {
                      final active = liveSessions.first;
                      final isPaid =
                          widget.enrollments.isEnrolled(active.courseId);
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.navy,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppTheme.rose.withAlpha(140),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.rose,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'LIVE NOW',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      active.title,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      active.subtitle,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              ElevatedButton(
                                onPressed: () => isPaid
                                    ? _handleJoinWorkshop(active)
                                    : widget.session
                                        .openCheckout(active.courseId),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isPaid
                                      ? AppTheme.emerald
                                      : AppTheme.coral,
                                  foregroundColor: Colors.white,
                                ),
                                child: Text(isPaid ? 'Join Live' : 'Pay & Join'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              SliverToBoxAdapter(child: _buildQuickStats(enrolled.length)),
              SliverToBoxAdapter(
                child: _sectionHeader(
                  'Continue Learning',
                  'Pick up where you left off',
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                sliver: SliverList.separated(
                  itemCount: enrolled.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, i) {
                    final item = enrolled[i];
                    final course = findCourse(item.courseId);
                    if (course == null) return const SizedBox.shrink();
                    final count3d = _enrolled3dModels
                        .where((m) => m.courseCode == course.id)
                        .length;
                    return _EnrolledCourseTile(
                      course: course,
                      progress: item.progress,
                      lastAccessed: item.lastAccessed,
                      model3dCount: count3d,
                      onOpenPlayer: () =>
                          widget.session.openCoursePlayer(course.id),
                    );
                  },
                ),
              ),
              if (_enrolled3dModels.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _sectionHeader(
                    'Interactive 3D Lab',
                    'Step-by-step 3D diagrams published for your courses',
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 148,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _enrolled3dModels.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) {
                        final model = _enrolled3dModels[i];
                        return InkWell(
                          onTap: () => widget.session.openCoursePlayer(
                            model.courseCode,
                            model3dId: model.id,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            width: 240,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppTheme.navy,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppTheme.periwinkle.withAlpha(90),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.view_in_ar_rounded,
                                      size: 16,
                                      color: AppTheme.periwinkle,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '3D INTERACTIVE',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.periwinkle,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  model.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const Spacer(),
                                Row(
                                  children: [
                                    Text(
                                      '${model.steps.length} steps',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        color: Colors.white70,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Interact →',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.emerald,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
              SliverToBoxAdapter(
                child: _sectionHeader(
                  'Recommended for You',
                  'Based on your activity',
                  showSeeAll: true,
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 220,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: recommendedCourses.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (ctx, i) {
                      final course = recommendedCourses[i];
                      return _RecommendedCard(
                        course: course,
                        onOpenCheckout: () =>
                            widget.session.openCheckout(course.id),
                      );
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _sectionHeader(
                  'Resource Library',
                  'Server docs, Google Drive videos/photos & question papers',
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                sliver: Builder(
                  builder: (ctx) {
                    final combined = _combinedDashboardResources;
                    return SliverList.separated(
                      itemCount: combined.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) => _ResourceTile(
                        resource: combined[i].resource,
                        material: combined[i].material,
                      ),
                    );
                  },
                ),
              ),
              SliverToBoxAdapter(
                child: _sectionHeader(
                  'Upcoming Sessions',
                  'Live workshops & tests',
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                sliver: SliverToBoxAdapter(
                  child: ListenableBuilder(
                    listenable: widget.enrollments,
                    builder: (ctx, _) {
                      final sessions = _upcomingSessions;
                      return Column(
                        children: [
                          for (var i = 0; i < sessions.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _UpcomingTile(
                              title: sessions[i].title,
                              subtitle: sessions[i].subtitle,
                              isLive: sessions[i].isLive,
                              isTest: sessions[i].isTest,
                              isPaid: widget.enrollments
                                  .isEnrolled(sessions[i].courseId),
                              onJoinLive: () =>
                                  _handleJoinWorkshop(sessions[i]),
                              onPayToJoin: () => widget.session
                                  .openCheckout(sessions[i].courseId),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGreeting(Course? continueCourse) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.coral, AppTheme.coralDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'STREAK: 14 DAYS',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              continueCourse != null
                  ? 'Ready to continue?'
                  : 'Start learning today',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.01,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              continueCourse != null
                  ? 'You\'re ${widget.enrollments.getEnrolled(continueCourse.id)?.progress ?? 0}% through "${continueCourse.title}"'
                  : 'Browse the catalog and enroll in your first course',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: Colors.white.withAlpha(200),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: continueCourse != null
                        ? () => widget.session.openCoursePlayer(continueCourse.id)
                        : _openAllCoursesSheet,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.coral,
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Resume Learning'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStats(int activeCoursesCount) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: _miniStat(
              '$activeCoursesCount',
              'Active\nCourses',
              Icons.menu_book_rounded,
              AppTheme.coral,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _miniStat(
              '42h',
              'Learning\nTime',
              Icons.schedule_rounded,
              AppTheme.emerald,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _miniStat(
              '87',
              'Avg Test\nScore',
              Icons.emoji_events_rounded,
              AppTheme.amber,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.ink,
              height: 1,
              letterSpacing: -0.02,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              color: AppTheme.muted,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    String title,
    String subtitle, {
    bool showSeeAll = false,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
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
          if (showSeeAll)
            TextButton(
              onPressed: _openAllCoursesSheet,
              child: Text(
                'See all',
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
}

class SliverToBoxAppBar extends StatelessWidget {
  final NavigationStore navigation;
  final String title;
  final String subtitle;
  final String languageCode;
  final ValueChanged<String> onLanguageChanged;

  const SliverToBoxAppBar({
    super.key,
    required this.navigation,
    required this.title,
    required this.subtitle,
    required this.languageCode,
    required this.onLanguageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                    letterSpacing: -0.02,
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
          BhashiniSwitcher(
            activeCode: languageCode,
            onChanged: onLanguageChanged,
            compact: true,
          ),
          const SizedBox(width: 8),
          const NotificationBell(),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: navigation.goLanding,
            icon: const Icon(Icons.logout_rounded, size: 16, color: Colors.redAccent),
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
}

class _EnrolledCourseTile extends StatelessWidget {
  final Course course;
  final int progress;
  final String lastAccessed;
  final int model3dCount;
  final VoidCallback onOpenPlayer;

  const _EnrolledCourseTile({
    required this.course,
    required this.progress,
    required this.lastAccessed,
    this.model3dCount = 0,
    required this.onOpenPlayer,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOpenPlayer,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.ink.withAlpha(8)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(course.gradient[0]), Color(course.gradient[1])],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(course.emoji, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$lastAccessed · ${course.lessons} lessons',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.muted,
                    ),
                  ),
                  if (model3dCount > 0) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.violetBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.view_in_ar_rounded,
                            size: 12,
                            color: AppTheme.violetFg,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$model3dCount 3D Interactive ${model3dCount == 1 ? 'Model' : 'Models'}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.violetFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: ProgressMeter(value: progress)),
                      const SizedBox(width: 8),
                      Text(
                        '$progress%',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.coral,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}

class _RecommendedCard extends StatelessWidget {
  final Course course;
  final VoidCallback onOpenCheckout;

  const _RecommendedCard({
    required this.course,
    required this.onOpenCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOpenCheckout,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.ink.withAlpha(8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 80,
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                gradient: LinearGradient(
                  colors: [Color(course.gradient[0]), Color(course.gradient[1])],
                ),
              ),
              alignment: Alignment.center,
              child: Text(course.emoji, style: const TextStyle(fontSize: 32)),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.category,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.coral,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    course.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 12,
                        color: AppTheme.amber,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        course.rating.toString(),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkSoft,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatINR(course.price),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResourceTile extends StatelessWidget {
  final Resource resource;
  final CourseMaterial? material;
  const _ResourceTile({required this.resource, this.material});

  IconData get _icon {
    switch (resource.type) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'recording':
      case 'video':
        return Icons.play_circle_outline;
      case 'photo':
      case 'image':
        return Icons.image_outlined;
      case 'test':
        return Icons.quiz_outlined;
      case 'assignment':
        return Icons.assignment_outlined;
      default:
        return Icons.note_outlined;
    }
  }

  Color get _color {
    switch (resource.type) {
      case 'pdf':
        return AppTheme.rose;
      case 'recording':
      case 'video':
        return AppTheme.coral;
      case 'photo':
      case 'image':
        return AppTheme.violet;
      case 'test':
        return AppTheme.periwinkleDark;
      case 'assignment':
        return AppTheme.amber;
      default:
        return AppTheme.emerald;
    }
  }

  Future<void> _handleOpen(BuildContext context, {required bool download}) async {
    final mat = material ??
        CourseMaterial(
          id: resource.id,
          title: resource.title,
          type: resource.type,
          size: resource.size,
          uploadedOn: resource.uploadedOn,
          downloads: 0,
          externalUrl: resource.externalUrl,
          storagePath: resource.storagePath,
        );
    final ok = await PersistenceRepository().openOrDownloadMaterial(
      mat,
      download: download,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? (download
                    ? 'Downloading "${resource.title}"...'
                    : 'Opening "${resource.title}"...')
                : 'Downloaded "${resource.title}"',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              resource.title,
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
            ),
            content: Text(
              'Source: ${resource.module}\nType: ${resource.type.toUpperCase()}\nSize: ${resource.size}\nUploaded: ${resource.uploadedOn}',
              style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _handleOpen(context, download: false);
                },
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('View'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  _handleOpen(context, download: true);
                },
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Download'),
              ),
            ],
          ),
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.ink.withAlpha(8)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _color.withAlpha(15),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(_icon, size: 20, color: _color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resource.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                  Text(
                    '${resource.module} · ${resource.size} · ${resource.uploadedOn}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.download_outlined, size: 20, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}

class _UpcomingTile extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool isLive;
  final bool isTest;
  final bool isPaid;
  final VoidCallback onJoinLive;
  final VoidCallback onPayToJoin;

  const _UpcomingTile({
    required this.title,
    required this.subtitle,
    required this.isLive,
    required this.isTest,
    required this.isPaid,
    required this.onJoinLive,
    required this.onPayToJoin,
  });

  @override
  State<_UpcomingTile> createState() => _UpcomingTileState();
}

class _UpcomingTileState extends State<_UpcomingTile> {
  bool _reminderSet = false;

  @override
  Widget build(BuildContext context) {
    final isLive = widget.isLive;
    final isTest = widget.isTest;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: (isLive ? AppTheme.rose : AppTheme.violet).withAlpha(15),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              isLive
                  ? Icons.videocam_rounded
                  : (isTest
                      ? Icons.assignment_turned_in_rounded
                      : Icons.event_rounded),
              size: 22,
              color: isLive ? AppTheme.rose : AppTheme.violet,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (isLive)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.rose,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'LIVE NOW',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Text(
                        isTest ? 'Test Tomorrow' : 'Workshop Soon',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.violet,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                Text(
                  widget.subtitle,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {
              if (isLive) {
                if (widget.isPaid) {
                  widget.onJoinLive();
                } else {
                  widget.onPayToJoin();
                }
              } else {
                setState(() => _reminderSet = !_reminderSet);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _reminderSet
                          ? (isTest ? 'Test reminder set!' : 'Workshop reminder set!')
                          : 'Reminder removed.',
                    ),
                    backgroundColor: AppTheme.coral,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _reminderSet
                  ? AppTheme.emerald
                  : (isLive && !widget.isPaid ? AppTheme.navy : null),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              isLive
                  ? (widget.isPaid ? 'Join' : 'Pay & Join')
                  : (_reminderSet ? 'Set ✓' : 'Remind'),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}