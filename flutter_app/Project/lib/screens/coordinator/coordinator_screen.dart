import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/state/navigation_state.dart';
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

  @override
  Widget build(BuildContext context) {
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
      case 'assignment':
        icon = Icons.assignment_outlined;
        color = AppTheme.amber;
        break;
      default:
        icon = Icons.note_outlined;
        color = AppTheme.emerald;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withAlpha(15), borderRadius: BorderRadius.circular(10)), alignment: Alignment.center, child: Icon(icon, size: 18, color: color)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.title, style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('$courseName · ${m.size} · ${m.downloads} downloads', style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppTheme.muted)),
              ],
            ),
          ),
          const Icon(Icons.download_outlined, size: 16, color: AppTheme.muted),
        ],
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
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
      child: InkWell(
        onTap: () => setState(() => _selectedCourseId = c.id),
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
        _buildSectionTitle('Upload Content', 'Upload videos, notes, or materials for this course'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _uploadButton('Upload Video', Icons.videocam_outlined, AppTheme.periwinkleDark)),
            const SizedBox(width: 10),
            Expanded(child: _uploadButton('Upload Notes', Icons.note_add_outlined, AppTheme.emerald)),
            const SizedBox(width: 10),
            Expanded(child: _uploadButton('Upload Material', Icons.upload_file_outlined, AppTheme.amber)),
          ],
        ),
        const SizedBox(height: 24),
        // Edit content button
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _showCoordinatorMessage('Course content editor opened for "${course.title}".'),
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
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
          child: Column(
            children: [
              ...course.materials.map((m) => _materialRow(m, course.title)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Test series management
        _buildSectionTitle('Test Series', 'Conduct and manage tests for this course'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: ElevatedButton.icon(onPressed: () => _showCoordinatorMessage('New test builder opened for "${course.title}".'), icon: const Icon(Icons.add_rounded, size: 18), label: const Text('Create Test'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(onPressed: () => _showCoordinatorMessage('Question Bank opened for "${course.title}".'), icon: const Icon(Icons.quiz_outlined, size: 16), label: const Text('Question Bank'))),
          ],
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Widget _uploadButton(String label, IconData icon, Color color) {
    return ElevatedButton.icon(
      onPressed: () => _showCoordinatorMessage('$label selected — ready to upload.'),
      style: ElevatedButton.styleFrom(backgroundColor: color.withAlpha(15), foregroundColor: color, elevation: 0, padding: const EdgeInsets.symmetric(vertical: 14)),
      icon: Icon(icon, size: 18),
      label: Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  // ============================================================
  // 3. Students Section
  // ============================================================

  Widget _buildStudentsSection() {
    final allStudents = assignedCourses.expand((c) => c.students.map((s) => (s, c.title))).toList();
    final activeCount = allStudents.where((s) => s.$1.status == 'Active').length;
    final atRiskCount = allStudents.where((s) => s.$1.status == 'At Risk').length;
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
                SizedBox(width: width, child: StatCard(label: 'Avg Score', value: '78.4', delta: '+2.1', icon: Icons.emoji_events_rounded, iconColor: AppTheme.violet)),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        _buildSectionTitle('Student List', 'Click a student to view detailed progress and test results'),
        const SizedBox(height: 12),
        ...allStudents.map((item) => _buildStudentDetailCard(item.$1, item.$2)),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppTheme.ink.withAlpha(8))),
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
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: statusColor.withAlpha(15), borderRadius: BorderRadius.circular(6)), child: Text(s.status, style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, color: statusColor))),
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
              PopupMenuButton<String>(onSelected: (v) {}, icon: const Icon(Icons.more_vert_rounded, color: AppTheme.muted, size: 18), itemBuilder: (ctx) => [const PopupMenuItem(value: 'edit', child: Text('Edit')), const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')), const PopupMenuItem(value: 'delete', child: Text('Delete'))]),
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
            ElevatedButton.icon(onPressed: () => _showCoordinatorMessage('Starting live session "${w.title}"...'), style: ElevatedButton.styleFrom(backgroundColor: AppTheme.rose), icon: const Icon(Icons.videocam_rounded, size: 16), label: const Text('Start Live Now'))
          else if (w.status == 'upcoming')
            Wrap(spacing: 8, runSpacing: 8, children: [OutlinedButton.icon(onPressed: () => _showCoordinatorMessage('Editing workshop "${w.title}".'), icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('Edit')), ElevatedButton.icon(onPressed: () => _showCoordinatorMessage('Notified ${w.registered} students about "${w.title}".'), icon: const Icon(Icons.notifications_active_outlined, size: 16), label: const Text('Notify Students'))])
          else if (w.status == 'completed')
            OutlinedButton.icon(onPressed: () => _showCoordinatorMessage('Opening recording for "${w.title}"...'), icon: const Icon(Icons.play_circle_outline, size: 16), label: const Text('View Recording'))
          else
            OutlinedButton.icon(onPressed: () => _showCoordinatorMessage('Published workshop "${w.title}".'), icon: const Icon(Icons.send_rounded, size: 16), label: const Text('Publish')),
        ],
      ),
    );
  }

  void _showCreateWorkshopModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppBreakpoints.formMax),
          child: Container(
            decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: AppTheme.ink.withAlpha(30), borderRadius: BorderRadius.circular(2)))),
                    const SizedBox(height: 20),
                    Text('Schedule Live Workshop', style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                    const SizedBox(height: 20),
                    _modalField('Workshop Title', 'e.g., Mechanics Doubt Session'),
                    const SizedBox(height: 12),
                    Row(children: [Expanded(child: _modalField('Date', 'Sep 16, 2026')), const SizedBox(width: 12), Expanded(child: _modalField('Time', '5:00 PM'))]),
                    const SizedBox(height: 12),
                    _modalField('Duration', '90 minutes'),
                    const SizedBox(height: 12),
                    _modalField('Course', 'Newtonian Mechanics'),
                    const SizedBox(height: 20),
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: () { Navigator.pop(ctx); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Workshop scheduled!', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)), backgroundColor: AppTheme.emerald, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))); }, style: ElevatedButton.styleFrom(backgroundColor: AppTheme.navy, padding: const EdgeInsets.symmetric(vertical: 14)), icon: const Icon(Icons.send_rounded, size: 16), label: const Text('Schedule Workshop'))),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modalField(String label, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.muted)),
        const SizedBox(height: 4),
        TextField(decoration: InputDecoration(hintText: hint)),
      ],
    );
  }

  // ============================================================
  // 6. Help & Chat Section
  // ============================================================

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
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppTheme.creamDark, borderRadius: BorderRadius.circular(14)),
                child: Text('Hi Dr. Ananya! How can we help you today? You can ask about course management, student data, payouts, or live workshops.', style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.inkSoft, height: 1.5)),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(color: AppTheme.creamDark, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppTheme.ink.withAlpha(10))),
                      child: TextField(
                        decoration: InputDecoration(hintText: 'Type your message...', hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.muted), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), suffixIcon: const Icon(Icons.send_rounded, color: AppTheme.periwinkleDark, size: 18)),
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
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.ink.withAlpha(8))),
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
