import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/state/course_sesssion_store.dart';
import 'package:shikshahub/state/enrollment_state.dart';
import 'package:shikshahub/widgets/document_preview_dialog.dart';
import 'package:shikshahub/widgets/interactive_3d_viewer.dart';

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
  List<CourseMaterial> _remoteMaterials = [];
  List<TestSeriesInfo> _remoteTests = [];
  List<Ai3dModel> _remote3dModels = [];
  Ai3dModel? _selected3dModel;
  int _lastSyncedRevision = -1;
  String? _loadedCourseId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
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
    _loadCourseResources();
  }

  Future<void> _loadCourseResources() async {
    final cid = widget.app2.activeCourseId;
    if (cid == null) return;
    _loadedCourseId = cid;
    final repo = PersistenceRepository();
    await repo.syncPlatformCourses();
    final courseTitle = findCourse(cid)?.title;
    final list = await repo.fetchCourseMaterials(
      courseCode: cid,
      courseTitle: courseTitle,
    );
    final tests = await repo.fetchTestSeriesForCourse(
      courseCode: cid,
      courseTitle: courseTitle,
    );
    final models = await repo.fetchAi3dModels(
      courseCode: cid,
      courseTitle: courseTitle,
    );
    if (mounted) {
      final requestedModelId = widget.app2.initial3dModelId;
      setState(() {
        _remoteMaterials = list;
        _remoteTests = tests;
        _remote3dModels = models;
        if (requestedModelId != null) {
          for (final m in models) {
            if (m.id == requestedModelId) {
              _selected3dModel = m;
              break;
            }
          }
          widget.app2.clearInitial3dModel();
          _tabController.index = 3;
        } else if (_selected3dModel != null &&
            !models.any((m) => m.id == _selected3dModel!.id)) {
          _selected3dModel = null;
        }
      });
    }
  }

  void _onTabChanged() {
    if (_tabController.index == 3 &&
        _selected3dModel == null &&
        _remote3dModels.isNotEmpty) {
      setState(() => _selected3dModel = _remote3dModels.first);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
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

    RealtimeSyncService? realtime;
    try {
      realtime = context.watch<RealtimeSyncService?>();
    } catch (_) {}
    if ((realtime != null && realtime.revision != _lastSyncedRevision) ||
        _loadedCourseId != course.id) {
      _lastSyncedRevision = realtime?.revision ?? _lastSyncedRevision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadCourseResources();
      });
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
                          Expanded(flex: 3, child: _buildCanvas(course, isWide: true)),
                          Expanded(flex: 2, child: _buildSidePanel(note, course, isWide: true)),
                        ],
                      );
                    }
                    if (_selected3dModel != null) {
                      return SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildCanvas(course, isWide: false),
                            SizedBox(
                              height: (constraints.maxHeight * 0.65).clamp(360.0, 520.0),
                              child: _buildSidePanel(note, course, isWide: false),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: [
                        Expanded(flex: 3, child: _buildCanvas(course, isWide: false)),
                        Expanded(flex: 2, child: _buildSidePanel(note, course, isWide: false)),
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

  Widget _buildCanvas(Course course, {required bool isWide}) {
    if (_selected3dModel != null) {
      final headerRow = Row(
        children: [
          OutlinedButton.icon(
            onPressed: () => setState(() => _selected3dModel = null),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 14 : 10,
                vertical: 8,
              ),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: Text(isWide ? 'Standard Canvas' : 'Back'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _remote3dModels.map((m) {
                  final active = m.id == _selected3dModel?.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        m.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                      selected: active,
                      onSelected: (_) =>
                          setState(() => _selected3dModel = m),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      );

      final viewer = Interactive3DViewer(
        model: _selected3dModel!,
        height: isWide ? 300 : 250,
      );

      return Container(
        margin: EdgeInsets.fromLTRB(
          isWide ? 16 : 10,
          isWide ? 16 : 6,
          isWide ? 16 : 10,
          isWide ? 16 : 10,
        ),
        child: isWide
            ? Column(
                children: [
                  headerRow,
                  const SizedBox(height: 8),
                  Expanded(
                    child: SingleChildScrollView(child: viewer),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  headerRow,
                  const SizedBox(height: 8),
                  viewer,
                ],
              ),
      );
    }

    return Container(
      margin: EdgeInsets.fromLTRB(
        isWide ? 16 : 10,
        isWide ? 16 : 6,
        isWide ? 16 : 10,
        isWide ? 16 : 10,
      ),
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
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (_remote3dModels.isNotEmpty)
                        InkWell(
                          onTap: () => setState(
                            () => _selected3dModel = _remote3dModels.first,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.navy,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.view_in_ar_rounded,
                                  size: 14,
                                  color: AppTheme.periwinkle,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'Open 3D Lab (${_remote3dModels.length})',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 2,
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

  Widget _buildSidePanel(LessonNote note, Course course, {required bool isWide}) {
    return Container(
      margin: EdgeInsets.fromLTRB(
        isWide ? 0 : 10,
        4,
        isWide ? 16 : 10,
        isWide ? 16 : 12,
      ),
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
              tabs: [
                const Tab(text: 'Notes'),
                const Tab(text: 'Syllabus'),
                const Tab(text: 'Resources'),
                Tab(text: _remote3dModels.isEmpty ? '3D Lab' : '3D Lab (${_remote3dModels.length})'),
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
                _build3dLabTab(),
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
                    widget.app3.updateProgress(
                      course.id,
                      pct,
                      lastLessonIndex: nextIdx,
                      completedLessonIndex: widget.app2.activeLessonIndex,
                    );
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('Next'),
                ),
              )
            else
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    widget.app3.updateProgress(
                      course.id,
                      100,
                      lastLessonIndex: widget.app2.activeLessonIndex,
                      completedLessonIndex: widget.app2.activeLessonIndex,
                    );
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

  Widget _build3dLabTab() {
    if (_remote3dModels.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.view_in_ar_rounded, size: 40, color: AppTheme.muted),
              const SizedBox(height: 10),
              Text(
                'No 3D Interactive Models Yet',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'When your coordinator publishes an AI 3D topic diagram for this course, it will appear here in real time.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _remote3dModels.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final model = _remote3dModels[i];
        final isActive = _selected3dModel?.id == model.id;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.violetBg : AppTheme.cream,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isActive ? AppTheme.violetFg : AppTheme.periwinkle.withAlpha(80),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.view_in_ar_rounded, size: 18, color: AppTheme.violetFg),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      model.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                model.summary,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppTheme.inkSoft,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${model.steps.length} steps · ${model.formula}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.violetFg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () => setState(() => _selected3dModel = model),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.navy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded, size: 16),
                    label: Text(isActive ? 'Active in 3D' : 'Interact in 3D'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResourcesTab() {
    final matchingAssigned = assignedCourses.where((ac) {
      final cid = widget.app2.activeCourseId;
      final cTitle = cid != null ? findCourse(cid)?.title.toLowerCase() : null;
      return ac.id == cid || (cTitle != null && ac.title.toLowerCase() == cTitle);
    });
    final assignedMats =
        matchingAssigned.expand((ac) => ac.materials).toList();
    final assignedTests =
        matchingAssigned.expand((ac) => ac.testSeries).toList();
    final seenMatIds = <String>{};
    final materialItems = <CourseMaterial>[];

    for (final m in [..._remoteMaterials, ...assignedMats]) {
      if (!seenMatIds.add(m.id)) continue;
      materialItems.add(m);
    }
    for (final r in resources) {
      if (!seenMatIds.add(r.id)) continue;
      materialItems.add(
        CourseMaterial(
          id: r.id,
          title: r.title,
          type: r.type,
          size: r.size,
          uploadedOn: r.uploadedOn,
          downloads: 0,
          externalUrl: r.externalUrl,
          storagePath: r.storagePath,
        ),
      );
    }

    final seenTestIds = <String>{};
    final testItems = <TestSeriesInfo>[];
    for (final t in [..._remoteTests, ...assignedTests]) {
      if (seenTestIds.add(t.id)) testItems.add(t);
    }

    final totalCount =
        _remote3dModels.length + materialItems.length + testItems.length;

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: totalCount,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, i) {
        if (i < _remote3dModels.length) {
          final model3d = _remote3dModels[i];
          return InkWell(
            onTap: () => setState(() => _selected3dModel = model3d),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.violetBg.withAlpha(110),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.periwinkle.withAlpha(90)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.view_in_ar_rounded,
                    size: 18,
                    color: AppTheme.violetFg,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          model3d.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                        Text(
                          '3D Interactive Model · ${model3d.steps.length} steps',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.violetFg,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.play_circle_fill_rounded,
                    size: 18,
                    color: AppTheme.violetFg,
                  ),
                ],
              ),
            ),
          );
        }

        final matIdx = i - _remote3dModels.length;
        if (matIdx < materialItems.length) {
          final m = materialItems[matIdx];
          final hasDriveLink =
              m.externalUrl != null && m.externalUrl!.trim().isNotEmpty;
          final hasServerDoc =
              m.storagePath != null && m.storagePath!.trim().isNotEmpty;
          final isDrive = PersistenceRepository.isGoogleDriveUrl(m.externalUrl);
          return InkWell(
            onTap: () => _handleStudentMaterialAction(m, download: false),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cream,
                borderRadius: BorderRadius.circular(12),
                border: hasDriveLink
                    ? Border.all(color: AppTheme.emerald.withAlpha(80))
                    : hasServerDoc
                        ? Border.all(color: AppTheme.periwinkle.withAlpha(100))
                        : null,
              ),
              child: Row(
                children: [
                  Icon(
                    m.type == 'pdf'
                        ? Icons.picture_as_pdf_outlined
                        : m.type == 'video' || m.type == 'recording'
                            ? Icons.play_circle_outline
                            : m.type == 'photo' || m.type == 'image'
                                ? Icons.image_outlined
                                : m.type == 'test'
                                    ? Icons.quiz_outlined
                                    : m.type == 'assignment'
                                        ? Icons.assignment_outlined
                                        : Icons.note_outlined,
                    size: 18,
                    color: hasDriveLink
                        ? AppTheme.emerald
                        : (hasServerDoc ? AppTheme.periwinkleDark : AppTheme.coral),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.ink,
                          ),
                        ),
                        if (hasDriveLink)
                          Text(
                            isDrive
                                ? 'Google Drive · Click to view / download'
                                : 'External Link · Click to open',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.emerald,
                            ),
                          )
                        else if (hasServerDoc)
                          Text(
                            'Server Document (${m.size}) · Tap to view or download',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.periwinkleDark,
                            ),
                          )
                        else
                          Text(
                            '${m.type.toUpperCase()} · ${m.size}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10.5,
                              color: AppTheme.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (hasDriveLink || hasServerDoc)
                    IconButton(
                      tooltip: 'View',
                      onPressed: () =>
                          _handleStudentMaterialAction(m, download: false),
                      icon: const Icon(Icons.visibility_outlined, size: 17),
                      color: AppTheme.inkSoft,
                      visualDensity: VisualDensity.compact,
                    ),
                  IconButton(
                    tooltip: 'Download',
                    onPressed: () =>
                        _handleStudentMaterialAction(m, download: true),
                    icon: Icon(
                      hasDriveLink
                          ? Icons.open_in_new_rounded
                          : Icons.download_outlined,
                      size: 18,
                    ),
                    color: hasDriveLink
                        ? AppTheme.emerald
                        : (hasServerDoc ? AppTheme.periwinkleDark : AppTheme.muted),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
          );
        }

        final t = testItems[matIdx - materialItems.length];
        final testMat = CourseMaterial(
          id: t.id,
          title: t.title,
          type: 'test',
          size: '${t.questions} Q · ${t.duration}',
          uploadedOn: t.scheduledOn,
          downloads: 0,
          externalUrl: t.resourceUrl,
          storagePath: t.storagePath,
        );
        final hasFile = (t.storagePath != null && t.storagePath!.isNotEmpty) ||
            (t.resourceUrl != null && t.resourceUrl!.isNotEmpty);
        return InkWell(
          onTap: hasFile
              ? () => _handleStudentMaterialAction(testMat, download: false)
              : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.amberBg.withAlpha(100),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.amber.withAlpha(70)),
            ),
            child: Row(
              children: [
                const Icon(Icons.quiz_outlined, size: 18, color: AppTheme.amberFg),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        'Test / Question Paper · ${t.questions} Q · ${t.duration}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10.5,
                          color: AppTheme.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasFile) ...[
                  IconButton(
                    tooltip: 'View',
                    onPressed: () =>
                        _handleStudentMaterialAction(testMat, download: false),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    color: AppTheme.inkSoft,
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    tooltip: 'Download',
                    onPressed: () =>
                        _handleStudentMaterialAction(testMat, download: true),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    color: AppTheme.amberFg,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleStudentMaterialAction(
    CourseMaterial m, {
    required bool download,
  }) async {
    if (!download) {
      await showDocumentPreviewDialog(context, m);
      return;
    }
    final res = await PersistenceRepository()
        .accessMaterial(m, download: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(res.message),
          backgroundColor: res.ok ? null : AppTheme.rose,
          behavior: SnackBarBehavior.floating,
        ),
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
