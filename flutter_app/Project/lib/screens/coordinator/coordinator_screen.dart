import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/screens/coordinator/live_workshop_room.dart';
import 'package:shikshahub/screens/coordinator/widgets/ai_3d_studio_card.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/platform_features_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/utils/file_picker_helper.dart';
import 'package:shikshahub/widgets/document_preview_dialog.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'package:shikshahub/widgets/shared_widgets.dart';

enum CoordinatorSection { dashboard, courses, students, payout, liveWorkshop, help }

class CoordinatorScreen extends StatefulWidget {
  final NavigationStore app;
  const CoordinatorScreen({super.key, required this.app});

  @override
  State<CoordinatorScreen> createState() => _CoordinatorScreenState();
}

class _CoordinatorScreenState extends State<CoordinatorScreen> {
  CoordinatorSection _activeSection = CoordinatorSection.dashboard;
  bool _sidebarCollapsed = false;
  String? _selectedCourseId;
  String _studentFilter = 'All';
  String _studentSearch = '';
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
    final repo = PersistenceRepository();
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
            text:
                'Hi! Synced your support conversation across sessions.',
          ))
          ..addAll(helpMsgs.map((m) => (isSupport: m.isSupport, text: m.text)));
      }
    });
  }

  @override
  void dispose() {
    _chatController.dispose();
    super.dispose();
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

    final isMobile = MediaQuery.of(context).size.width < AppBreakpoints.tablet;
    if (isMobile) {
      return _buildMobileLayout();
    }
    return _buildDesktopLayout();
  }

  // ============================================================
  // Desktop Layout
  // ============================================================

  Widget _buildDesktopLayout() {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SafeArea(
        child: Row(
          children: [
            _buildSidebar(),
            Expanded(child: _buildContentArea()),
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
        title: Text(
          _sectionTitle,
          style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink),
        ),
        actions: [
          const NotificationBell(),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(child: _buildContentArea()),
    );
  }

  // ============================================================
  // Sidebar
  // ============================================================

  Widget _buildSidebar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: _sidebarCollapsed ? 72 : 260,
      color: AppTheme.navy,
      child: SafeArea(
        right: false,
        child: _buildSidebarContent(isMobile: false),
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
                child: const Icon(Icons.cast_for_education_rounded, color: AppTheme.periwinkle, size: 20),
              ),
              if (!_sidebarCollapsed || isMobile) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Coordinator', style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
                      Text('Dr. Ananya Rao', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.white.withAlpha(120))),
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
                    child: Icon(Icons.chevron_left_rounded, color: Colors.white.withAlpha(120), size: 18),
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
              _navItem(Icons.dashboard_rounded, 'Dashboard', CoordinatorSection.dashboard, isMobile),
              _navItem(Icons.menu_book_rounded, 'Courses', CoordinatorSection.courses, isMobile),
              _navItem(Icons.people_alt_rounded, 'Students', CoordinatorSection.students, isMobile),
              _navItem(Icons.payments_rounded, 'Payout', CoordinatorSection.payout, isMobile),
              _navItem(Icons.videocam_rounded, 'Live Workshop', CoordinatorSection.liveWorkshop, isMobile),
              _navItem(Icons.help_outline_rounded, 'Help & Chat', CoordinatorSection.help, isMobile),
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
                decoration: BoxDecoration(color: Colors.white.withAlpha(8), borderRadius: BorderRadius.circular(8)),
                alignment: Alignment.center,
                child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: InkWell(
            onTap: widget.app.goLanding,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: _sidebarCollapsed && !isMobile ? 0 : 14, vertical: 11),
              decoration: BoxDecoration(color: Colors.red.withAlpha(15), borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisAlignment: _sidebarCollapsed && !isMobile ? MainAxisAlignment.center : MainAxisAlignment.start,
                children: [
                  const Icon(Icons.logout_rounded, color: Colors.redAccent, size: 18),
                  if (!_sidebarCollapsed || isMobile) ...[
                    const SizedBox(width: 12),
                    Text('Logout', style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.redAccent)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _navItem(IconData icon, String label, CoordinatorSection section, bool isMobile) {
    final active = _activeSection == section;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeSection = section;
          _selectedCourseId = null;
        });
        if (isMobile) Navigator.pop(context);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: EdgeInsets.symmetric(horizontal: _sidebarCollapsed && !isMobile ? 0 : 14, vertical: 11),
        decoration: BoxDecoration(color: active ? AppTheme.periwinkle.withAlpha(25) : Colors.transparent, borderRadius: BorderRadius.circular(10)),
        child: Row(
          mainAxisAlignment: _sidebarCollapsed && !isMobile ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: active ? AppTheme.periwinkle : Colors.white.withAlpha(120)),
            if (!_sidebarCollapsed || isMobile) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? Colors.white : Colors.white.withAlpha(160)),
                ),
              ),
              if (active) Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppTheme.periwinkle, shape: BoxShape.circle)),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Content Area
  // ============================================================

  String get _sectionTitle {
    switch (_activeSection) {
      case CoordinatorSection.dashboard: return 'Dashboard';
      case CoordinatorSection.courses: return _selectedCourseId != null ? 'Course Detail' : 'Courses';
      case CoordinatorSection.students: return 'Students';
      case CoordinatorSection.payout: return 'Payout';
      case CoordinatorSection.liveWorkshop: return 'Live Workshop';
      case CoordinatorSection.help: return 'Help & Chat';
    }
  }

  String get _sectionSubtitle {
    switch (_activeSection) {
      case CoordinatorSection.dashboard: return 'Overview of your courses, materials, students, and tests';
      case CoordinatorSection.courses: return _selectedCourseId != null ? 'Manage course content, videos, materials, and tests' : 'Your assigned courses — click to manage content';
      case CoordinatorSection.students: return 'Student progress and test series results';
      case CoordinatorSection.payout: return 'Your salary and payout history';
      case CoordinatorSection.liveWorkshop: return 'Schedule and launch live classes';
      case CoordinatorSection.help: return 'Support and documentation';
    }
  }

  Widget _buildContentArea() {
    return Container(
      color: AppTheme.cream,
      child: Column(
        children: [
          if (MediaQuery.of(context).size.width >= AppBreakpoints.tablet) _buildTopBar(),
          Expanded(
            child: SingleChildScrollView(
              child: MaxWidthBox(
                maxWidth: AppBreakpoints.dashboardMax,
                horizontalPadding: 24,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 32),
                  child: _buildActiveSection(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(color: AppTheme.cream, border: Border(bottom: BorderSide(color: AppTheme.ink.withAlpha(8)))),
      child: Row(
        children: [
          InkWell(
            onTap: _selectedCourseId != null ? () => setState(() => _selectedCourseId = null) : widget.app.goLanding,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppTheme.ink.withAlpha(15))),
              alignment: Alignment.center,
              child: Icon(_selectedCourseId != null ? Icons.arrow_back_rounded : Icons.home_rounded, size: 18, color: AppTheme.ink),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_sectionTitle, style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.ink, letterSpacing: -0.02)),
                Text(_sectionSubtitle, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.muted)),
              ],
            ),
          ),
          const NotificationBell(),
        ],
      ),
    );
  }

  Widget _buildActiveSection() {
    switch (_activeSection) {
      case CoordinatorSection.dashboard: return _buildDashboardSection();
      case CoordinatorSection.courses: return _selectedCourseId != null ? _buildCourseDetail() : _buildCoursesSection();
      case CoordinatorSection.students: return _buildStudentsSection();
      case CoordinatorSection.payout: return _buildPayoutSection();
      case CoordinatorSection.liveWorkshop: return _buildLiveWorkshopSection();
      case CoordinatorSection.help: return _buildHelpSection();
    }
  }

  // ============================================================
  // 1. Dashboard Section
  // ============================================================

  Widget _buildDashboardSection() {
    final totalCourses = assignedCourses.length;
    final totalStudents = assignedCourses.fold(0, (s, c) => s + c.studentsCount);
    final totalActive = assignedCourses.fold(0, (s, c) => s + c.activeStudents);
    final totalTests = assignedCourses.fold(0, (s, c) => s + c.testSeriesCount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // KPI Cards
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 700 ? 4 : 2;
            final spacing = 14.0;
            final width = (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(width: width, child: StatCard(label: 'Leading Courses', value: '$totalCourses', delta: '+1', icon: Icons.menu_book_rounded, iconColor: AppTheme.periwinkleDark)),
                SizedBox(width: width, child: StatCard(label: 'Total Students', value: '$totalStudents', delta: '+8.2%', icon: Icons.people_alt_rounded, iconColor: AppTheme.emerald)),
                SizedBox(width: width, child: StatCard(label: 'Active Students', value: '$totalActive', delta: '+5.1%', icon: Icons.trending_up_rounded, iconColor: AppTheme.amber)),
                SizedBox(width: width, child: StatCard(label: 'Test Series', value: '$totalTests', delta: '+2', icon: Icons.quiz_rounded, iconColor: AppTheme.violet)),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        // My Assigned Courses
        _buildSectionTitle('My Assigned Courses', 'Click a course to manage content, upload videos & materials'),
        const SizedBox(height: 12),
        ...assignedCourses.map((c) => _buildAssignedCourseCard(c)),
        const SizedBox(height: 24),
        // Material overview
        _buildSectionTitle('Recent Materials', 'Uploaded notes and resources across courses'),
        const SizedBox(height: 12),
        _buildMaterialsOverview(),
        const SizedBox(height: 24),
        // Student data overview
        _buildSectionTitle('Student Data', 'Active students and progress overview'),
        const SizedBox(height: 12),
        _buildStudentDataOverview(totalActive, totalStudents),
        const SizedBox(height: 24),
        // Test series overview
        _buildSectionTitle('Test Series', 'Tests across all your courses'),
        const SizedBox(height: 12),
        _buildTestSeriesOverview(),
      ],
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink, letterSpacing: -0.01)),
        const SizedBox(height: 4),
        Text(subtitle, style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted)),
      ],
    );
  }

  Widget _buildAssignedCourseCard(AssignedCourse c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
      child: InkWell(
        onTap: () => setState(() {
          _activeSection = CoordinatorSection.courses;
          _selectedCourseId = c.id;
        }),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: AppTheme.periwinkle.withAlpha(15), borderRadius: BorderRadius.circular(14)),
              alignment: Alignment.center,
              child: Text(c.emoji, style: const TextStyle(fontSize: 28)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.title, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text('${c.videoCount}/${c.totalVideos} videos · ${c.materials.length} materials · ${c.testSeriesCount} tests', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.muted)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.people_outline_rounded, size: 13, color: AppTheme.muted),
                      const SizedBox(width: 4),
                      Text('${c.activeStudents}/${c.studentsCount} active', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.inkSoft, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 12),
                      Icon(Icons.trending_up_rounded, size: 13, color: AppTheme.muted),
                      const SizedBox(width: 4),
                      Text('${c.avgProgress}% avg', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.inkSoft, fontWeight: FontWeight.w500)),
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

  Widget _buildMaterialsOverview() {
    final allMaterials = assignedCourses.expand((c) => c.materials.map((m) => (m, c.title))).take(5).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
      child: Column(
        children: [
          ...allMaterials.map((item) => _materialRow(item.$1, item.$2)),
        ],
      ),
    );
  }

  Widget _materialRow(CourseMaterial m, String courseName) {
    IconData icon;
    Color color;
    switch (m.type) {
      case 'pdf':
        icon = Icons.picture_as_pdf_outlined;
        color = AppTheme.rose;
        break;
      case 'video':
        icon = Icons.play_circle_outline;
        color = AppTheme.periwinkleDark;
        break;
      case 'photo':
      case 'image':
        icon = Icons.image_outlined;
        color = AppTheme.violet;
        break;
      case 'assignment':
        icon = Icons.assignment_outlined;
        color = AppTheme.amber;
        break;
      case 'test':
        icon = Icons.quiz_outlined;
        color = AppTheme.coral;
        break;
      default:
        icon = Icons.note_outlined;
        color = AppTheme.emerald;
    }
    final hasDrive =
        m.externalUrl != null && m.externalUrl!.trim().isNotEmpty;
    final hasServer =
        m.storagePath != null && m.storagePath!.trim().isNotEmpty;
    final badgeLabel =
        hasDrive ? 'Google Drive' : (hasServer ? 'Server' : 'Not uploaded');
    final badgeColor = hasDrive
        ? AppTheme.emerald
        : (hasServer ? AppTheme.periwinkleDark : AppTheme.amberFg);
    return InkWell(
      onTap: (hasDrive || hasServer)
          ? () => showDocumentPreviewDialog(context, m)
          : null,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withAlpha(15), borderRadius: BorderRadius.circular(10)), alignment: Alignment.center, child: Icon(icon, size: 18, color: color)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(m.title, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withAlpha(22),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeLabel,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text('$courseName · ${m.size} · ${m.downloads} downloads', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.muted)),
                ],
              ),
            ),
            if (hasDrive || hasServer) ...[
              IconButton(
                tooltip: 'View',
                onPressed: () => showDocumentPreviewDialog(context, m),
                icon: const Icon(Icons.visibility_outlined, size: 17),
                color: AppTheme.inkSoft,
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                tooltip: 'Download',
                onPressed: () async {
                  final res = await PersistenceRepository()
                      .accessMaterial(m, download: true);
                  if (!mounted) return;
                  _showCoordinatorMessage(res.message);
                },
                icon: Icon(
                  hasDrive
                      ? Icons.open_in_new_rounded
                      : Icons.download_outlined,
                  size: 17,
                ),
                color: hasDrive ? AppTheme.emerald : AppTheme.periwinkleDark,
                visualDensity: VisualDensity.compact,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStudentDataOverview(int active, int total) {
    return LayoutBuilder(
      builder: (ctx, c) {
        final crossCount = c.maxWidth > 500 ? 3 : 1;
        final spacing = 14.0;
        final width = (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            SizedBox(width: width, child: _miniStatCard('Active', '$active', AppTheme.emerald, Icons.check_circle_rounded)),
            SizedBox(width: width, child: _miniStatCard('Total', '$total', AppTheme.periwinkleDark, Icons.people_alt_rounded)),
            SizedBox(width: width, child: _miniStatCard('At Risk', '5', AppTheme.rose, Icons.warning_amber_rounded)),
          ],
        );
      },
    );
  }

  Widget _miniStatCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.ink.withAlpha(8))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.ink, height: 1, letterSpacing: -0.02)),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.muted)),
        ],
      ),
    );
  }

  Widget _buildTestSeriesOverview() {
    final allTests = assignedCourses.expand((c) => c.testSeries.map((t) => (t, c.title))).toList();
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
      child: Column(
        children: [
          ...allTests.map((item) => _testSeriesRow(item.$1, item.$2)),
        ],
      ),
    );
  }

  Widget _testSeriesRow(TestSeriesInfo t, String courseName) {
    Color statusColor;
    IconData statusIcon;
    switch (t.status) {
      case 'live':
        statusColor = AppTheme.rose;
        statusIcon = Icons.radio_button_checked;
        break;
      case 'scheduled':
        statusColor = AppTheme.amber;
        statusIcon = Icons.schedule_rounded;
        break;
      case 'completed':
        statusColor = AppTheme.emerald;
        statusIcon = Icons.check_circle_rounded;
        break;
      default:
        statusColor = AppTheme.muted;
        statusIcon = Icons.edit_note_rounded;
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.ink.withAlpha(5)))),
      child: Row(
        children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: statusColor.withAlpha(15), borderRadius: BorderRadius.circular(10)), alignment: Alignment.center, child: Icon(statusIcon, size: 18, color: statusColor)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('$courseName · ${t.questions} Q · ${t.duration}', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.muted)),
              ],
            ),
          ),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: statusColor.withAlpha(15), borderRadius: BorderRadius.circular(6)), child: Text(t.status, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor))),
        ],
      ),
    );
  }

  // ============================================================
  // 2. Courses Section (list + detail)
  // ============================================================

  Widget _buildCoursesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your Courses', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.ink, letterSpacing: -0.02)),
        const SizedBox(height: 4),
        Text('Click a course to upload videos, edit content, upload materials, and conduct tests', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted)),
        const SizedBox(height: 20),
        ...assignedCourses.map((c) => _buildCourseListCard(c)),
      ],
    );
  }

  Widget _buildCourseListCard(AssignedCourse c) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.ink.withAlpha(8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _selectedCourseId = c.id),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(width: 56, height: 56, decoration: BoxDecoration(color: AppTheme.periwinkle.withAlpha(15), borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(c.emoji, style: const TextStyle(fontSize: 28))),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.title, style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                      const SizedBox(height: 4),
                      Text('${c.category} · ${c.studentsCount} students · ${c.videoCount}/${c.totalVideos} videos', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Course Detail (when a course is selected)
  // ============================================================

  Widget _buildCourseDetail() {
    final course = assignedCourses.firstWhere((c) => c.id == _selectedCourseId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => setState(() => _selectedCourseId = null),
          style: TextButton.styleFrom(
            foregroundColor: AppTheme.navy,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          ),
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text('Back to Courses'),
        ),
        const SizedBox(height: 8),
        // Course header
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: AppTheme.navy, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Container(width: 56, height: 56, decoration: BoxDecoration(color: AppTheme.periwinkle.withAlpha(30), borderRadius: BorderRadius.circular(14)), alignment: Alignment.center, child: Text(course.emoji, style: const TextStyle(fontSize: 28))),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                    Text('${course.category} · ${course.studentsCount} students · ${course.activeStudents} active', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: Colors.white.withAlpha(140))),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Quick stats
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 500 ? 4 : 2;
            final spacing = 12.0;
            final width = (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(width: width, child: _detailStat('Videos', '${course.videoCount}/${course.totalVideos}', Icons.play_circle_outline_rounded, AppTheme.periwinkleDark)),
                SizedBox(width: width, child: _detailStat('Materials', '${course.materials.length}', Icons.folder_outlined, AppTheme.amber)),
                SizedBox(width: width, child: _detailStat('Students', '${course.studentsCount}', Icons.people_outline_rounded, AppTheme.emerald)),
                SizedBox(width: width, child: _detailStat('Tests', '${course.testSeriesCount}', Icons.quiz_outlined, AppTheme.violet)),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        // Upload section
        _buildSectionTitle(
          'Upload Content',
          'Small documents (≤ 10 MB) upload to server; videos, photos & large files use Google Drive',
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (ctx, c) {
            final buttons = [
              _uploadButton(course, 'Upload Notes', 'notes', Icons.note_add_outlined, AppTheme.emerald),
              _uploadButton(course, 'Upload Material', 'pdf', Icons.upload_file_outlined, AppTheme.amber),
              ElevatedButton.icon(
                onPressed: () => _openShareDriveLinkDialog(
                  course,
                  initialType: 'video',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.periwinkleDark.withAlpha(15),
                  foregroundColor: AppTheme.periwinkleDark,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.perm_media_outlined, size: 18),
                label: Text(
                  'Video / Photo (Drive)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ];
            if (c.maxWidth < 520) {
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: buttons.map((b) => SizedBox(width: c.maxWidth, child: b)).toList(),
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
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _openShareDriveLinkDialog(course),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.emerald,
              side: BorderSide(color: AppTheme.emerald.withAlpha(120)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.add_to_drive_rounded, size: 18),
            label: const Text('Share Google Drive Link (Notes / Video / PDF)'),
          ),
        ),
        const SizedBox(height: 24),
        // AI 3D Interactive Model Studio
        _buildSectionTitle(
          'AI 3D Interactive Lab',
          'Generate interactive 3D models & step-by-step diagrams for students',
        ),
        const SizedBox(height: 12),
        Ai3dStudioCard(
          course: course,
          onNotify: _showCoordinatorMessage,
        ),
        const SizedBox(height: 24),
        // Edit content button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _openEditCourseDialog(course),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('Edit Course Content'),
          ),
        ),
        const SizedBox(height: 24),
        // Materials list
        _buildSectionTitle('Course Materials', 'Uploaded notes and resources'),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
          child: course.materials.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No materials uploaded yet.',
                    style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
                  ),
                )
              : Column(
                  children: [
                    ...course.materials.map((m) => _materialRow(m, course.title)),
                  ],
                ),
        ),
        const SizedBox(height: 24),
        // Test series management
        _buildSectionTitle('Test Series', 'Conduct and manage tests for this course'),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (ctx, c) {
            final buttons = [
              ElevatedButton.icon(
                onPressed: () => _openCreateTestDialog(course),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Create Test'),
              ),
              ElevatedButton.icon(
                onPressed: () => _uploadTestFile(course),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.periwinkle.withAlpha(25),
                  foregroundColor: AppTheme.periwinkleDark,
                  elevation: 0,
                ),
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text('Upload Test File'),
              ),
              OutlinedButton.icon(
                onPressed: () => _openQuestionBankDialog(course),
                icon: const Icon(Icons.quiz_outlined, size: 16),
                label: const Text('Question Bank'),
              ),
            ];
            if (c.maxWidth < 520) {
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: buttons.map((b) => SizedBox(width: c.maxWidth, child: b)).toList(),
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
        const SizedBox(height: 12),
        ...course.testSeries.map((t) => _testSeriesRow(t, course.title)),
      ],
    );
  }

  Widget _detailStat(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withAlpha(8), borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          Text(value, style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.ink, height: 1, letterSpacing: -0.02)),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w600)),
        ],
      ),
    );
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
      style: ElevatedButton.styleFrom(backgroundColor: color.withAlpha(15), foregroundColor: color, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14)),
      icon: Icon(icon, size: 18),
      label: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600)),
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
        videoCount: materialType == 'video' ? course.videoCount + 1 : course.videoCount,
        totalVideos: materialType == 'video' ? course.totalVideos + 1 : course.totalVideos,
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
        videoCount: res.type == 'video' ? course.videoCount + 1 : course.videoCount,
        totalVideos: res.type == 'video' ? course.totalVideos + 1 : course.totalVideos,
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
      _showCoordinatorMessage('Shared Google Drive link "${added.title}" with students.');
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
    final nextCat = values[1].trim().isEmpty ? course.category : values[1].trim();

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
          (label: 'Questions', initialValue: '20', keyboardType: TextInputType.number),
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
    PersistenceRepository().upsertTestSeries(courseTitle: course.title, item: created);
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${course.testSeries.length} test sets configured for this course:',
                style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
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
  // 3. Students Section
  // ============================================================

  Widget _buildStudentsSection() {
    final allStudents = [
      ..._liveStudentProgress.map((e) => (e.student, e.courseTitle)),
      ...assignedCourses.expand((c) => c.students.map((s) => (s, c.title))),
    ];
    final activeCount = allStudents.where((s) => s.$1.status == 'Active').length;
    final atRiskCount = allStudents.where((s) => s.$1.status == 'At Risk').length;
    final avgScore = allStudents.isEmpty
        ? '0.0'
        : (allStudents.fold<int>(0, (sum, s) => sum + s.$1.avgScore) / allStudents.length).toStringAsFixed(1);

    final filteredStudents = allStudents.where((item) {
      final s = item.$1;
      final courseName = item.$2;
      if (_studentFilter != 'All' && s.status != _studentFilter) return false;
      if (_studentSearch.trim().isNotEmpty) {
        final q = _studentSearch.trim().toLowerCase();
        return s.name.toLowerCase().contains(q) || courseName.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Student Progress', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.ink, letterSpacing: -0.02)),
        const SizedBox(height: 4),
        Text('Track student progress and test series results across all courses', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted)),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 700 ? 4 : 2;
            final spacing = 14.0;
            final width = (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(width: width, child: StatCard(label: 'Total Students', value: '${allStudents.length}', icon: Icons.people_alt_rounded, iconColor: AppTheme.periwinkleDark)),
                SizedBox(width: width, child: StatCard(label: 'Active', value: '$activeCount', delta: '+5%', icon: Icons.check_circle_rounded, iconColor: AppTheme.emerald)),
                SizedBox(width: width, child: StatCard(label: 'At Risk', value: '$atRiskCount', delta: '2 new', icon: Icons.warning_amber_rounded, iconColor: AppTheme.amber, positive: false)),
                SizedBox(width: width, child: StatCard(label: 'Avg Score', value: avgScore, delta: '+2.1', icon: Icons.emoji_events_rounded, iconColor: AppTheme.violet)),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['All', 'Active', 'At Risk', 'Inactive'].map((label) {
                final active = _studentFilter == label;
                return ChoiceChip(
                  label: Text(label),
                  selected: active,
                  onSelected: (_) => setState(() => _studentFilter = label),
                );
              }).toList(),
            ),
            SizedBox(
              width: 240,
              child: TextField(
                onChanged: (val) => setState(() => _studentSearch = val),
                decoration: InputDecoration(
                  hintText: 'Search student or course...',
                  hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
                  prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppTheme.muted),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: AppTheme.ink.withAlpha(12)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: AppTheme.ink.withAlpha(12)),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildSectionTitle('Student List', 'Click a student to view detailed progress and test results'),
        const SizedBox(height: 12),
        if (filteredStudents.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.ink.withAlpha(8)),
            ),
            child: Center(
              child: Text(
                'No students match the current filter.',
                style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
              ),
            ),
          )
        else
          ...filteredStudents.map((item) => _buildStudentDetailCard(item.$1, item.$2)),
      ],
    );
  }

  Widget _buildStudentDetailCard(StudentProgress s, String courseName) {
    Color statusColor;
    switch (s.status) {
      case 'Active':
        statusColor = AppTheme.emerald;
        break;
      case 'At Risk':
        statusColor = AppTheme.rose;
        break;
      default:
        statusColor = AppTheme.muted;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppTheme.ink.withAlpha(8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openStudentDetailDialog(s, courseName),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(width: 44, height: 44, decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.periwinkle, AppTheme.lavender]), borderRadius: BorderRadius.circular(12)), alignment: Alignment.center, child: Text(s.avatar, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.navy))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.ink)),
                      Text('$courseName · ${s.testsCompleted} tests · ${s.avgScore} avg · ${s.lastActive}', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.muted)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: ProgressMeter(value: s.progress, height: 5)),
                          const SizedBox(width: 8),
                          Text('${s.progress}%', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: s.progress >= 70 ? AppTheme.emerald : AppTheme.coral)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: statusColor.withAlpha(15), borderRadius: BorderRadius.circular(6)), child: Text(s.status, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor))),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, size: 18, color: AppTheme.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openStudentDetailDialog(StudentProgress s, String courseName) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.name),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(courseName, style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted)),
              const SizedBox(height: 16),
              Text('Course Progress: ${s.progress}%', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ProgressMeter(value: s.progress, height: 6),
              const SizedBox(height: 14),
              Text('Tests Completed: ${s.testsCompleted}', style: GoogleFonts.plusJakartaSans(fontSize: 13)),
              const SizedBox(height: 4),
              Text('Average Score: ${s.avgScore}%', style: GoogleFonts.plusJakartaSans(fontSize: 13)),
              const SizedBox(height: 4),
              Text('Last Active: ${s.lastActive}', style: GoogleFonts.plusJakartaSans(fontSize: 13)),
              const SizedBox(height: 4),
              Text('Status: ${s.status}', style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600)),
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
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 4. Payout Section
  // ============================================================

  Widget _buildPayoutSection() {
    final currentSalary = 85000;
    final totalEarned = payoutHistory.fold(0, (s, p) => s + p.amount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Payout & Salary', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.ink, letterSpacing: -0.02)),
        const SizedBox(height: 4),
        Text('Your salary details and payout history', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted)),
        const SizedBox(height: 20),
        // Current salary card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppTheme.navy, AppTheme.navyLight]), borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Current Month Salary', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: Colors.white.withAlpha(140))),
                    const SizedBox(height: 8),
                    Text(formatINR(currentSalary), style: GoogleFonts.plusJakartaSans(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.03)),
                    const SizedBox(height: 8),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: AppTheme.amber.withAlpha(30), borderRadius: BorderRadius.circular(999)), child: Text('Processing', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.amber))),
                  ],
                ),
              ),
              Container(width: 64, height: 64, decoration: BoxDecoration(color: AppTheme.periwinkle.withAlpha(30), borderRadius: BorderRadius.circular(16)), alignment: Alignment.center, child: const Icon(Icons.payments_rounded, color: AppTheme.periwinkle, size: 32)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Summary stats
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 700 ? 3 : 1;
            final spacing = 14.0;
            final width = (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(width: width, child: StatCard(label: 'Total Earned', value: formatINR(totalEarned), icon: Icons.account_balance_wallet_rounded, iconColor: AppTheme.emerald)),
                SizedBox(width: width, child: StatCard(label: 'Monthly Salary', value: formatINR(currentSalary), icon: Icons.payments_rounded, iconColor: AppTheme.periwinkleDark)),
                SizedBox(width: width, child: StatCard(label: 'Next Payout', value: 'Sep 15', icon: Icons.event_rounded, iconColor: AppTheme.amber)),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        // Payout history
        _buildSectionTitle('Payout History', 'Your salary payments over the last 6 months'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(color: AppTheme.creamDark, borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
                child: Row(
                  children: [
                    Expanded(flex: 2, child: Text('Month', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.muted))),
                    Expanded(flex: 2, child: Text('Amount', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.muted))),
                    Expanded(flex: 2, child: Text('Paid On', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.muted))),
                    Expanded(flex: 1, child: Text('Status', style: GoogleFonts.plusJakartaSans(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.muted))),
                  ],
                ),
              ),
              ...payoutHistory.map((p) => _buildPayoutRow(p)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPayoutRow(PayoutRecord p) {
    Color statusColor;
    switch (p.status) {
      case 'Paid':
        statusColor = AppTheme.emerald;
        break;
      case 'Processing':
        statusColor = AppTheme.amber;
        break;
      case 'Pending':
        statusColor = AppTheme.rose;
        break;
      default:
        statusColor = AppTheme.muted;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.ink.withAlpha(5)))),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(p.month, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.ink))),
          Expanded(flex: 2, child: Text(formatINR(p.amount), style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.ink))),
          Expanded(flex: 2, child: Text(p.paidOn, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.muted))),
          Expanded(flex: 1, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: statusColor.withAlpha(15), borderRadius: BorderRadius.circular(6)), child: Text(p.status, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor)))),
        ],
      ),
    );
  }

  // ============================================================
  // 5. Live Workshop Section
  // ============================================================

  Widget _buildLiveWorkshopSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Live Workshops', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.ink, letterSpacing: -0.02)),
                  Text('Schedule and launch live classes for your students', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted)),
                ],
              ),
            ),
            ElevatedButton.icon(onPressed: () => _showCreateWorkshopModal(), icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Schedule Live')),
          ],
        ),
        const SizedBox(height: 20),
        ...liveWorkshops.map((w) => _buildWorkshopCard(w)),
      ],
    );
  }

  Widget _buildWorkshopCard(LiveWorkshop w) {
    Color statusColor;
    IconData statusIcon;
    String statusLabel;
    switch (w.status) {
      case 'live':
        statusColor = AppTheme.rose;
        statusIcon = Icons.radio_button_checked;
        statusLabel = 'LIVE NOW';
        break;
      case 'upcoming':
        statusColor = AppTheme.amber;
        statusIcon = Icons.schedule_rounded;
        statusLabel = 'UPCOMING';
        break;
      case 'completed':
        statusColor = AppTheme.emerald;
        statusIcon = Icons.check_circle_rounded;
        statusLabel = 'COMPLETED';
        break;
      default:
        statusColor = AppTheme.muted;
        statusIcon = Icons.edit_note_rounded;
        statusLabel = 'DRAFT';
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: statusColor.withAlpha(15), borderRadius: BorderRadius.circular(6)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(statusIcon, size: 10, color: statusColor), const SizedBox(width: 3), Text(statusLabel, style: GoogleFonts.plusJakartaSans(fontSize: 9, fontWeight: FontWeight.w700, color: statusColor))])),
              const Spacer(),
              PopupMenuButton<String>(
                onSelected: (v) {
                  final idx = liveWorkshops.indexWhere((item) => item.id == w.id);
                  if (idx == -1) return;
                  if (v == 'edit') {
                    _showCreateWorkshopModal(existing: w);
                  } else if (v == 'duplicate') {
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
                  } else if (v == 'delete') {
                    setState(() {
                      liveWorkshops.removeAt(idx);
                    });
                    _showCoordinatorMessage('Deleted "${w.title}".');
                  }
                },
                icon: const Icon(Icons.more_vert_rounded, color: AppTheme.muted, size: 18),
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                  if (w.status != 'completed')
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(w.title, style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.ink)),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.event_outlined, size: 14, color: AppTheme.muted),
              const SizedBox(width: 4),
              Text(w.scheduledOn, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.inkSoft, fontWeight: FontWeight.w500)),
              const SizedBox(width: 14),
              Icon(Icons.timer_outlined, size: 14, color: AppTheme.muted),
              const SizedBox(width: 4),
              Text(w.duration, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.inkSoft, fontWeight: FontWeight.w500)),
              const SizedBox(width: 14),
              Icon(Icons.people_outline_rounded, size: 14, color: AppTheme.muted),
              const SizedBox(width: 4),
              Text('${w.registered} registered', style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.inkSoft, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 16),
          if (w.status == 'live')
            ElevatedButton.icon(
              onPressed: () => _launchLiveWorkshopRoom(w),
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rose),
              icon: const Icon(Icons.videocam_rounded, size: 16),
              label: const Text('Start Live Now'),
            )
          else if (w.status == 'upcoming')
            Wrap(spacing: 8, runSpacing: 8, children: [
              ElevatedButton.icon(
                onPressed: () => _launchLiveWorkshopRoom(w),
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rose),
                icon: const Icon(Icons.videocam_rounded, size: 16),
                label: const Text('Start Live Now'),
              ),
              OutlinedButton.icon(onPressed: () => _showCreateWorkshopModal(existing: w), icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('Edit')),
              ElevatedButton.icon(onPressed: () => _showCoordinatorMessage('Notified ${w.registered} students about "${w.title}".'), icon: const Icon(Icons.notifications_active_outlined, size: 16), label: const Text('Notify Students')),
            ])
          else if (w.status == 'completed')
            OutlinedButton.icon(
              onPressed: () => _showCoordinatorMessage(
                'Recording ready for "${w.title}" (${w.recordingUrl ?? 'available'}).',
              ),
              icon: const Icon(Icons.play_circle_outline, size: 16),
              label: const Text('View Recording'),
            )
          else
            OutlinedButton.icon(
              onPressed: () {
                final idx = liveWorkshops.indexWhere((item) => item.id == w.id);
                if (idx != -1) {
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
                }
              },
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Publish'),
            ),
        ],
      ),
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
      existing == null ? 'Workshop "${result.title}" scheduled!' : 'Updated "${result.title}".',
    );
  }

  // ============================================================
  // 6. Help & Chat Section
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
        Text('Help & Chat', style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.ink, letterSpacing: -0.02)),
        const SizedBox(height: 4),
        Text('Get support and chat with the team', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted)),
        const SizedBox(height: 20),
        // Quick help cards
        LayoutBuilder(
          builder: (ctx, c) {
            final crossCount = c.maxWidth > 600 ? 3 : 1;
            final spacing = 14.0;
            final width = (c.maxWidth - spacing * (crossCount - 1)) / crossCount;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                SizedBox(width: width, child: _helpCard(Icons.chat_bubble_outline_rounded, 'Live Chat', 'Chat with support team', AppTheme.periwinkleDark)),
                SizedBox(width: width, child: _helpCard(Icons.menu_book_rounded, 'Documentation', 'Read guides & tutorials', AppTheme.emerald)),
                SizedBox(width: width, child: _helpCard(Icons.play_circle_outline_rounded, 'Video Tutorials', 'Watch how-to videos', AppTheme.amber)),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        // Chat preview
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(width: 40, height: 40, decoration: const BoxDecoration(color: AppTheme.periwinkle, shape: BoxShape.circle), alignment: Alignment.center, child: const Icon(Icons.support_agent, color: AppTheme.navy, size: 20)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Support Team', style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.ink)),
                        Text('Usually replies in 5 minutes', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.emerald)),
                      ],
                    ),
                  ),
                  Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppTheme.emerald, shape: BoxShape.circle)),
                ],
              ),
              const SizedBox(height: 16),
              ..._chatMessages.map(
                (msg) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Align(
                    alignment: msg.isSupport ? Alignment.centerLeft : Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: msg.isSupport ? AppTheme.creamDark : AppTheme.periwinkle.withAlpha(25),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        msg.text,
                        style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.inkSoft, height: 1.5),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(color: AppTheme.creamDark, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppTheme.ink.withAlpha(10))),
                      child: TextField(
                        controller: _chatController,
                        onSubmitted: (_) => _sendChatMessage(),
                        decoration: InputDecoration(
                          hintText: 'Type your message...',
                          hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          suffixIcon: IconButton(
                            onPressed: _sendChatMessage,
                            icon: const Icon(Icons.send_rounded, color: AppTheme.periwinkleDark, size: 18),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // FAQ
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: AppTheme.ink.withAlpha(8)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Frequently Asked Questions', style: GoogleFonts.plusJakartaSans(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                const SizedBox(height: 16),
                ..._faqs.map((f) => ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(f.$1, style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.ink)),
                  children: [Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(f.$2, style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.inkSoft, height: 1.5)))],
                )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  final List<(String, String)> _faqs = [
    ('How do I upload videos?', 'Go to the Courses section, click on a course, and use the "Upload Video" button in the Upload Content area.'),
    ('How do I create a test series?', 'Navigate to a course detail page and click "Create Test" in the Test Series section.'),
    ('When will I receive my payout?', 'Payouts are processed on the 15th of each month. Check the Payout section for your history.'),
    ('How do I start a live workshop?', 'Go to the Live Workshop section, schedule a workshop, and click "Start Live Now" when it\'s time.'),
  ];

  Widget _helpCard(IconData icon, String title, String subtitle, Color color) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.ink.withAlpha(8))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 40, height: 40, decoration: BoxDecoration(color: color.withAlpha(15), borderRadius: BorderRadius.circular(10)), alignment: Alignment.center, child: Icon(icon, size: 20, color: color)),
          const SizedBox(height: 12),
          Text(title, style: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.ink)),
          const SizedBox(height: 4),
          Text(subtitle, style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.muted)),
        ],
      ),
    );
  }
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
        TextField(controller: controller, decoration: InputDecoration(hintText: hint)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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
                  _field('Workshop Title', 'e.g., Mechanics Doubt Session', _titleCtrl),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _field('Date', 'Sep 16, 2026', _dateCtrl)),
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
                            id: existing?.id ?? 'lw-${DateTime.now().millisecondsSinceEpoch}',
                            title: title,
                            scheduledOn: '${_dateCtrl.text.trim()}, ${_timeCtrl.text.trim()}',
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
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: Text(existing == null ? 'Schedule Workshop' : 'Save Workshop'),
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
      setState(() => _error = 'Please enter a valid https:// or Google Drive URL.');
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
                DropdownMenuItem(value: 'notes', child: Text('Notes / Study Guide')),
                DropdownMenuItem(value: 'video', child: Text('Recorded Lecture Video (Drive)')),
                DropdownMenuItem(value: 'photo', child: Text('Photo / Diagram Image (Drive)')),
                DropdownMenuItem(value: 'pdf', child: Text('Large Course Material / PDF (Drive)')),
                DropdownMenuItem(value: 'assignment', child: Text('Assignment / Practice Sheet')),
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
