import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/mock_data.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';

import '../../theme/app_theme.dart';
import '../../widgets/shared_widgets.dart';
import 'widget/checkpoint_quiz_dialog.dart';

/// Course player with Interactive Animation Canvas + lesson notes side panel.
class CoursePlayerScreen extends StatefulWidget {
  final NavigationStore app;
  final CourseSessionStore app2;
  final EnrollmentStore app3;

  const CoursePlayerScreen({
    super.key,
    required this.app,
    required this.app2,
    required this.app3,
  });

  @override
  State<CoursePlayerScreen> createState() => _CoursePlayerScreenState();
}

class _CoursePlayerScreenState extends State<CoursePlayerScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final AnimationController _orbitController;
  late final AnimationController _pulseController;
  late final AnimationController _blockController;

  // Animation canvas interactive params
  double _mass = 1.0;
  double _force = 10.0;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _blockController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _blockController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _orbitController.dispose();
    _pulseController.dispose();
    _blockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.app2.activeCourseId != null
        ? findCourse(widget.app2.activeCourseId!)
        : null;
    if (course == null) {
      return const Scaffold(body: Center(child: Text('Course not found')));
    }
    final notes = lessonNotesForCourse(course);
    final lessonIdx = widget.app2.activeLessonIndex.clamp(0, notes.length - 1);
    final note = notes[lessonIdx];
    final enrolled = widget.app3.getEnrolled(course.id);
    final progress = enrolled?.progress ?? 0;

    return Scaffold(
      body: Container(
        color: AppTheme.cream,
        child: SafeArea(
          child: Column(
            children: [
              // Header bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    InkWell(
                      onTap: widget.app2.closeCoursePlayer,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.ink.withAlpha(15)),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.arrow_back_rounded, size: 20, color: AppTheme.ink),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                          Text(
                            'Lesson ${lessonIdx + 1} of ${notes.length} · ${course.instructor}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    //BhashiniSwitcher(activeCode: widget.app3.activeLanguage, onChanged: widget.app3.setLanguage, compact: true),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      onSelected: (v) {
                        final msg = switch (v) {
                          'bookmark' => 'Lesson bookmarked!',
                          'download' => 'Downloading lesson for offline access...',
                          'report' => 'Issue reported to your instructor.',
                          _ => 'Action completed.',
                        };
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(msg),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.ink.withAlpha(15)),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(Icons.more_horiz_rounded, size: 20, color: AppTheme.ink),
                      ),
                      itemBuilder: (ctx) => [
                        const PopupMenuItem(value: 'bookmark', child: Text('Bookmark lesson')),
                        const PopupMenuItem(value: 'download', child: Text('Download for offline')),
                        const PopupMenuItem(value: 'report', child: Text('Report issue')),
                      ],
                    ),
                  ],
                ),
              ),
              // Progress bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      '$progress% complete',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: ProgressMeter(value: progress, height: 4)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Main content: animation canvas + side notes
              Expanded(
                child: LayoutBuilder(
                  builder: (ctx, constraints) {
                    final isWide = constraints.maxWidth > 900;
                    if (isWide) {
                      return Row(
                        children: [
                          Expanded(flex: 3, child: _buildCanvas(course)),
                          Expanded(flex: 2, child: _buildSidePanel(note, course)),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Expanded(flex: 3, child: _buildCanvas(course)),
                        Expanded(flex: 2, child: _buildSidePanel(note, course)),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Interactive Animation Canvas (Touch-friendly responsive activity view)
  // ============================================================

  Widget _buildCanvas(Course course) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(course.gradient[0]), Color(course.gradient[1])],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Background grid
            CustomPaint(
              size: Size.infinite,
              painter: _GridPainter(),
            ),
            // Animated physics scene
            Positioned.fill(
              child: _buildPhysicsScene(),
            ),
            // Top label
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(40),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.animation, size: 14, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          'INTERACTIVE ANIMATION',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.05,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () async {
                      final notes = lessonNotesForCourse(course);
                      final note = notes[
                          widget.app2.activeLessonIndex.clamp(0, notes.length - 1)];
                      await showDialog<bool>(
                        context: context,
                        builder: (_) => CheckpointQuizDialog(
                          courseId: course.id,
                          courseCategory: course.category,
                          lessonTitle: note.title,
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.quiz_rounded,
                            size: 14,
                            color: AppTheme.coral,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Checkpoint Quiz',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.coral,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(40),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'L${widget.app2.activeLessonIndex + 1}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Bottom controls
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildCanvasControls(course),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhysicsScene() {
    return AnimatedBuilder(
      animation: Listenable.merge([_orbitController, _pulseController, _blockController]),
      builder: (ctx, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: _PhysicsScenePainter(
            orbitValue: _orbitController.value,
            pulseValue: _pulseController.value,
            blockValue: _blockController.value,
            mass: _mass,
            force: _force,
            isPlaying: _isPlaying,
          ),
        );
      },
    );
  }

  Widget _buildCanvasControls(Course course) {
    final isMath = course.category == 'Mathematics';
    final isBio = course.category == 'Biology';
    final isChem = course.category == 'Chemistry';

    final p1Label = isMath ? 'Coeff a' : isBio ? 'Zoom' : isChem ? 'Temp' : 'Mass';
    final p1Unit = isMath ? '' : isBio ? 'x' : isChem ? 'K' : 'kg';
    final p2Label = isMath ? 'Shift c' : isBio ? 'ATP' : isChem ? 'Rate' : 'Force';
    final p2Unit = isMath ? '' : isBio ? 'mol' : isChem ? 'x' : 'N';
    final formula = isMath
        ? 'y = ax² + c'
        : isBio
            ? 'C₆H₁₂O₆ → ATP'
            : isChem
                ? 'k = A·e^(-Ea/RT)'
                : 'F = m × a';
    final outputText = isMath
        ? 'Δ = ${(_force * _force - 4 * _mass).toStringAsFixed(1)}'
        : isBio
            ? '${(_force * 1.2).toStringAsFixed(0)} ATP'
            : isChem
                ? 'k = ${(_force / _mass).toStringAsFixed(2)}'
                : 'a = ${(_force / _mass).toStringAsFixed(2)} m/s²';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withAlpha(120)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Sliders
          Row(
            children: [
              Expanded(
                child: _sliderControl(
                  p1Label,
                  _mass,
                  0.5,
                  5.0,
                  p1Unit,
                  (v) => setState(() => _mass = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _sliderControl(
                  p2Label,
                  _force,
                  1.0,
                  30.0,
                  p2Unit,
                  (v) => setState(() => _force = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Play/pause + result
          Row(
            children: [
              InkWell(
                onTap: () {
                  setState(() => _isPlaying = !_isPlaying);
                  if (_isPlaying) {
                    _orbitController.repeat();
                    _pulseController.repeat();
                    _blockController.repeat(reverse: true);
                  } else {
                    _orbitController.stop();
                    _pulseController.stop();
                    _blockController.stop();
                  }
                },
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: AppTheme.coral,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withAlpha(40)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formula,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        outputText,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sliderControl(String label, double value, double min, double max, String unit, ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white.withAlpha(200),
              ),
            ),
            Text(
              '${value.toStringAsFixed(1)} $unit',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white.withAlpha(40),
            thumbColor: Colors.white,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Side Panel — Lesson notes, syllabus, resources
  // ============================================================

  Widget _buildSidePanel(LessonNote note, Course course) {
    return Container(
      margin: const EdgeInsets.only(right: 16, bottom: 16, top: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.ink.withAlpha(8)),
      ),
      child: Column(
        children: [
          // Tabs
          Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.ink.withAlpha(8))),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: AppTheme.coral,
              unselectedLabelColor: AppTheme.muted,
              indicatorColor: AppTheme.coral,
              indicatorSize: TabBarIndicatorSize.label,
              labelStyle: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(text: 'Notes'),
                Tab(text: 'Syllabus'),
                Tab(text: 'Resources'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildNotesTab(note, course),
                _buildSyllabusTab(course),
                _buildResourcesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesTab(LessonNote note, Course course) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Current lesson header
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.coral.withAlpha(8),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.coral,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.app2.activeLessonIndex + 1}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Current Lesson',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.coral,
                        letterSpacing: 0.05,
                      ),
                    ),
                    Text(
                      note.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Concept',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.muted,
            letterSpacing: 0.05,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          note.content,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.inkSoft,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Key Points',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.muted,
            letterSpacing: 0.05,
          ),
        ),
        const SizedBox(height: 8),
        ...note.keyPoints.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppTheme.coral,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: AppTheme.inkSoft,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            )),
        const SizedBox(height: 16),
        // Lesson navigation
        Row(
          children: [
            if (widget.app2.activeLessonIndex > 0)
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => widget.app2.setLessonIndex(widget.app2.activeLessonIndex - 1),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: const Text('Previous'),
                ),
              )
            else
              const Spacer(),
            const SizedBox(width: 8),
            if (widget.app2.activeLessonIndex < lessonNotesForCourse(course).length - 1)
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final notes = lessonNotesForCourse(course);
                    final nextIdx = widget.app2.activeLessonIndex + 1;
                    widget.app2.setLessonIndex(nextIdx);
                    final pct = (((nextIdx + 1) / notes.length) * 100).round();
                    widget.app3.updateProgress(course.id, pct);
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('Next'),
                ),
              )
            else
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    widget.app3.updateProgress(course.id, 100);
                    widget.app2.closeCoursePlayer();
                  },
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Finish'),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildSyllabusTab(Course course) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: course.syllabus.length,
      itemBuilder: (ctx, i) {
        final m = course.syllabus[i];
        final isCurrent = i == widget.app2.activeLessonIndex;
        final isDone = i < widget.app2.activeLessonIndex;
        return InkWell(
          onTap: () {
            if (i < lessonNotesForCourse(course).length) widget.app2.setLessonIndex(i);
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isCurrent ? AppTheme.coral.withAlpha(8) : AppTheme.cream,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isCurrent ? AppTheme.coral : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isDone
                        ? AppTheme.emerald
                        : isCurrent
                            ? AppTheme.coral
                            : AppTheme.ink.withAlpha(10),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: isDone
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                      : Text(
                          '${i + 1}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isCurrent ? Colors.white : AppTheme.muted,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        '${m.lessons} lessons${m.preview ? ' · Preview' : ''}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isCurrent ? Icons.play_circle_filled : Icons.play_circle_outline,
                  color: isCurrent ? AppTheme.coral : AppTheme.muted,
                  size: 22,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildResourcesTab() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: resources.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        final r = resources[i];
        return InkWell(
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Downloading "${r.title}" (${r.size})...'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  r.type == 'pdf'
                      ? Icons.picture_as_pdf_outlined
                      : r.type == 'recording'
                          ? Icons.play_circle_outline
                          : r.type == 'assignment'
                              ? Icons.assignment_outlined
                              : Icons.note_outlined,
                  size: 18,
                  color: AppTheme.coral,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    r.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
                const Icon(Icons.download_outlined, size: 16, color: AppTheme.muted),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================
// Custom painters for the animation canvas
// ============================================================

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withAlpha(15)
      ..strokeWidth = 1;
    const step = 30.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PhysicsScenePainter extends CustomPainter {
  final double orbitValue;
  final double pulseValue;
  final double blockValue;
  final double mass;
  final double force;
  final bool isPlaying;

  _PhysicsScenePainter({
    required this.orbitValue,
    required this.pulseValue,
    required this.blockValue,
    required this.mass,
    required this.force,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 30);

    // Orbiting electrons
    for (int i = 0; i < 3; i++) {
      final angle = orbitValue * 2 * math.pi + (i * 2 * math.pi / 3);
      final radius = 100.0;
      final pos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      // Orbit ring
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = Colors.white.withAlpha(30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      // Electron
      canvas.drawCircle(
        pos,
        8,
        Paint()..color = Colors.white.withAlpha(220),
      );
      // Glow
      canvas.drawCircle(
        pos,
        14,
        Paint()..color = Colors.white.withAlpha(60),
      );
    }

    // Central nucleus with pulse
    final pulseRadius = 24 + (pulseValue * 8);
    canvas.drawCircle(
      center,
      pulseRadius + 12,
      Paint()..color = Colors.white.withAlpha(40),
    );
    canvas.drawCircle(
      center,
      pulseRadius,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      center,
      pulseRadius - 6,
      Paint()..color = Colors.orange.withAlpha(150),
    );

    // Mass block at bottom
    final blockY = size.height - 100;
    final blockX = isPlaying
        ? size.width * 0.3 + (blockValue * size.width * 0.4)
        : size.width * 0.5;
    final blockSize = 40.0 + (mass * 8);

    // Ground line
    canvas.drawLine(
      Offset(0, blockY + blockSize / 2 + 10),
      Offset(size.width, blockY + blockSize / 2 + 10),
      Paint()
        ..color = Colors.white.withAlpha(80)
        ..strokeWidth = 2,
    );

    // Force arrow
    final arrowStart = Offset(blockX + blockSize / 2 + 10, blockY);
    final arrowEnd = Offset(blockX + blockSize / 2 + 10 + force * 4, blockY);
    canvas.drawLine(
      arrowStart,
      arrowEnd,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    // Arrowhead
    canvas.drawPath(
      Path()
        ..moveTo(arrowEnd.dx, arrowEnd.dy)
        ..lineTo(arrowEnd.dx - 8, arrowEnd.dy - 5)
        ..lineTo(arrowEnd.dx - 8, arrowEnd.dy + 5)
        ..close(),
      Paint()..color = Colors.white,
    );

    // Block
    final blockRect = Rect.fromCenter(
      center: Offset(blockX, blockY),
      width: blockSize,
      height: blockSize,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(blockRect, const Radius.circular(8)),
      Paint()..color = Colors.white.withAlpha(220),
    );

    // Mass label
    final tp = TextPainter(
      text: TextSpan(
        text: '${mass.toStringAsFixed(1)} kg',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppTheme.ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset(blockX - tp.width / 2, blockY - tp.height / 2));

    // Velocity indicator
    if (isPlaying) {
      final vTp = TextPainter(
        text: TextSpan(
          text: 'v = ${(force / mass * 2).toStringAsFixed(1)} m/s →',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      vTp.layout();
      vTp.paint(canvas, Offset(blockX, blockY - blockSize / 2 - 20));
    }
  }

  @override
  bool shouldRepaint(covariant _PhysicsScenePainter oldDelegate) =>
      orbitValue != oldDelegate.orbitValue ||
      pulseValue != oldDelegate.pulseValue ||
      blockValue != oldDelegate.blockValue ||
      mass != oldDelegate.mass ||
      force != oldDelegate.force ||
      isPlaying != oldDelegate.isPlaying;
}
