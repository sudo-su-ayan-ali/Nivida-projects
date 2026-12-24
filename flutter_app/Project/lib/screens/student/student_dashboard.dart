import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/mock_data.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/state/navigation_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';
import '../landing/checkout_sheet.dart';
import 'course_player_screen.dart';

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

class _StudentDashboardState extends State<StudentDashboard> {
  String _languageCode = 'en';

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

    final enrolled = widget.enrollments.enrolled;
    final continueCourse =
        enrolled.isNotEmpty ? findCourse(enrolled.first.courseId) : null;
    final recommendedCourses = courses
        .where((c) => !widget.enrollments.isEnrolled(c.id))
        .take(6)
        .toList();

    return Stack(
      children: [
        Scaffold(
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
                    return _EnrolledCourseTile(
                      course: course,
                      progress: item.progress,
                      lastAccessed: item.lastAccessed,
                      onOpenPlayer: () =>
                          widget.session.openCoursePlayer(course.id),
                    );
                  },
                ),
              ),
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
                  'PDFs, recordings & assignments',
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                sliver: SliverList.separated(
                  itemCount: resources.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) =>
                      _ResourceTile(resource: resources[i]),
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
                sliver: SliverList.separated(
                  itemCount: 3,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) => _UpcomingTile(
                    index: i,
                    onJoinLive: () => widget.session.openCoursePlayer('c3'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
        if (widget.session.checkoutCourseId != null)
          Positioned.fill(
            child: Material(
              color: Colors.black.withAlpha(120),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 560,
                    maxHeight: MediaQuery.of(context).size.height * 0.85,
                  ),
                  child: SingleChildScrollView(
                    child: CheckoutSheet(
                      courseId: widget.session.checkoutCourseId!,
                      app: widget.navigation,
                      app2: widget.session,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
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
  final VoidCallback onOpenPlayer;

  const _EnrolledCourseTile({
    required this.course,
    required this.progress,
    required this.lastAccessed,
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
  const _ResourceTile({required this.resource});

  IconData get _icon {
    switch (resource.type) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'recording':
        return Icons.play_circle_outline;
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
        return AppTheme.coral;
      case 'assignment':
        return AppTheme.amber;
      default:
        return AppTheme.emerald;
    }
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
              'Module: ${resource.module}\nType: ${resource.type.toUpperCase()}\nSize: ${resource.size}\nUploaded: ${resource.uploadedOn}',
              style: GoogleFonts.plusJakartaSans(fontSize: 13, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Close'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Downloaded "${resource.title}"'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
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
  final int index;
  final VoidCallback onJoinLive;

  const _UpcomingTile({
    required this.index,
    required this.onJoinLive,
  });

  @override
  State<_UpcomingTile> createState() => _UpcomingTileState();
}

class _UpcomingTileState extends State<_UpcomingTile> {
  bool _reminderSet = false;

  @override
  Widget build(BuildContext context) {
    final isLive = widget.index == 0;
    final isTest = widget.index == 1;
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
                  isLive
                      ? 'Cell Biology — Live Microscopy'
                      : isTest
                          ? 'Mechanics Mock Test — 60 Q'
                          : 'Organic Chemistry Workshop',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                Text(
                  isLive
                      ? 'Dr. Meera Nair · Started 5 min ago'
                      : isTest
                          ? 'Sep 10, 10:00 AM · 180 min'
                          : 'Sep 08, 4:00 PM · 90 min',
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
                widget.onJoinLive();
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
              backgroundColor: _reminderSet ? AppTheme.emerald : null,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              isLive
                  ? 'Join'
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