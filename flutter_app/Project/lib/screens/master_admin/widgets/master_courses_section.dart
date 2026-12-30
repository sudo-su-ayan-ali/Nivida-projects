import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'master_admin_components.dart';
import 'master_course_card.dart';

class MasterCoursesSection extends StatefulWidget {
  final CourseType? selectedFilter;
  final ValueChanged<CourseType?> onFilterChanged;

  const MasterCoursesSection({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
  });

  @override
  State<MasterCoursesSection> createState() => _MasterCoursesSectionState();
}

class _MasterCoursesSectionState extends State<MasterCoursesSection> {
  String _searchQuery = '';
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    _syncCourses();
  }

  Future<void> _syncCourses() async {
    final changed = await PersistenceRepository().syncPlatformCourses();
    if (changed && mounted) {
      setState(() {});
    }
  }

  List<Course> get _filteredCourses {
    return courses.where((c) {
      if (widget.selectedFilter != null && c.type != widget.selectedFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return c.title.toLowerCase().contains(q) ||
            c.category.toLowerCase().contains(q) ||
            c.instructor.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  void _showFeedback(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? Colors.red.shade700 : AppTheme.emerald,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _openCourseEditor({Course? course}) async {
    final result = await showDialog<_CourseEditorResult>(
      context: context,
      builder: (ctx) => _CourseEditorDialog(existing: course),
    );
    if (result == null) return;

    setState(() {
      if (result.deleted && course != null) {
        courses.removeWhere((c) => c.id == course.id);
      } else if (result.course != null) {
        if (course == null) {
          courses.insert(0, result.course!);
        } else {
          final index = courses.indexWhere((c) => c.id == course.id);
          if (index != -1) {
            courses[index] = result.course!;
          }
        }
      }
    });

    if (result.deleted && course != null) {
      PersistenceRepository().deletePlatformCourse(course.id);
      _showFeedback('Removed "${course.title}".');
    } else if (result.course != null) {
      PersistenceRepository().upsertPlatformCourse(result.course!);
      _showFeedback(
        course == null
            ? 'Added "${result.course!.title}".'
            : 'Updated "${result.course!.title}".',
      );
    }
  }

  String get _selectedFilterLabel => switch (widget.selectedFilter) {
        CourseType.animation => 'Animation',
        CourseType.standard => 'Standard',
        CourseType.live => 'Live',
        null => 'All',
      };

  @override
  Widget build(BuildContext context) {
    RealtimeSyncService? realtime;
    try {
      realtime = context.watch<RealtimeSyncService?>();
    } catch (_) {}
    if (realtime != null && realtime.revision != _lastSyncedRevision) {
      _lastSyncedRevision = realtime.revision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncCourses();
      });
    }

    final filteredCourses = _filteredCourses;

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
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'All Courses',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.ink,
                        letterSpacing: -0.02,
                      ),
                    ),
                    MasterPillBadge(
                      label: '${filteredCourses.length} shown',
                      color: AppTheme.periwinkleDark,
                      backgroundColor: AppTheme.lavender,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${filteredCourses.length} courses across ${coordinators.length} coordinators',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: () => _openCourseEditor(),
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
              label: const Text('Add Course'),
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
              MasterFilterChipStrip(
                options: const ['All', 'Animation', 'Standard', 'Live'],
                selected: _selectedFilterLabel,
                onSelected: (label) {
                  final next = switch (label) {
                    'Animation' => CourseType.animation,
                    'Standard' => CourseType.standard,
                    'Live' => CourseType.live,
                    _ => null,
                  };
                  widget.onFilterChanged(next);
                },
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search courses or instructors...',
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
        if (filteredCourses.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.ink.withAlpha(9)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.menu_book_outlined,
                  size: 36,
                  color: AppTheme.muted,
                ),
                const SizedBox(height: 10),
                Text(
                  'No courses match the current filter',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Try clearing the search or add a new course.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 980
                  ? 3
                  : width >= 620
                      ? 2
                      : 1;
              const gap = 14.0;
              final cardWidth =
                  columns == 1 ? width : (width - gap * (columns - 1)) / columns;

              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: filteredCourses
                    .map(
                      (course) => SizedBox(
                        width: cardWidth,
                        child: MasterCourseCard(
                          course: course,
                          onManage: () => _openCourseEditor(course: course),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }
}

class _CourseEditorResult {
  final Course? course;
  final bool deleted;

  const _CourseEditorResult({this.course, this.deleted = false});
}

class _CourseEditorDialog extends StatefulWidget {
  final Course? existing;

  const _CourseEditorDialog({this.existing});

  @override
  State<_CourseEditorDialog> createState() => _CourseEditorDialogState();
}

class _CourseEditorDialogState extends State<_CourseEditorDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _subtitleCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _instructorCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _lessonsCtrl;
  late final TextEditingController _durationCtrl;
  late CourseType _type;
  late CourseLevel _level;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _subtitleCtrl = TextEditingController(text: e?.subtitle ?? '');
    _categoryCtrl = TextEditingController(text: e?.category ?? 'Physics');
    _instructorCtrl = TextEditingController(
      text: e?.instructor ??
          (coordinators.isNotEmpty ? coordinators.first.name : ''),
    );
    _priceCtrl = TextEditingController(text: e?.price.toString() ?? '2499');
    _lessonsCtrl = TextEditingController(text: e?.lessons.toString() ?? '24');
    _durationCtrl = TextEditingController(text: e?.duration ?? '12h 00m');
    _type = e?.type ?? CourseType.animation;
    _level = e?.level ?? CourseLevel.intermediate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _categoryCtrl.dispose();
    _instructorCtrl.dispose();
    _priceCtrl.dispose();
    _lessonsCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final instructor = _instructorCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Course title is required.');
      return;
    }
    if (instructor.isEmpty) {
      setState(() => _error = 'Instructor name is required.');
      return;
    }

    final existing = widget.existing;
    final price = int.tryParse(_priceCtrl.text.trim()) ?? existing?.price ?? 0;
    final lessons =
        int.tryParse(_lessonsCtrl.text.trim()) ?? existing?.lessons ?? 10;
    final category = _categoryCtrl.text.trim().isEmpty
        ? 'General'
        : _categoryCtrl.text.trim();
    final subtitle = _subtitleCtrl.text.trim().isEmpty
        ? 'Interactive ${_type.label.toLowerCase()} course'
        : _subtitleCtrl.text.trim();
    final duration = _durationCtrl.text.trim().isEmpty
        ? '10h 00m'
        : _durationCtrl.text.trim();

    final saved = Course(
      id: existing?.id ?? 'course-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      subtitle: subtitle,
      type: _type,
      level: _level,
      category: category,
      org: existing?.org ?? 'Greenfield Academy',
      instructor: instructor,
      rating: existing?.rating ?? 4.8,
      students: existing?.students ?? 0,
      duration: duration,
      lessons: lessons,
      price: price,
      originalPrice: existing?.originalPrice,
      tags: existing?.tags ?? [category, _type.label],
      gradient: existing?.gradient ?? const [0xFF6366F1, 0xFF8B5CF6],
      emoji: _type.emoji,
      syllabus: existing?.syllabus ??
          [
            SyllabusModule(title: 'Module 1: Introduction', lessons: lessons),
          ],
    );

    Navigator.pop(context, _CourseEditorResult(course: saved));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppBreakpoints.formMax),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEdit ? 'Manage Course' : 'Add New Course',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: AppTheme.muted),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _DialogField(label: 'Course Title', controller: _titleCtrl),
              const SizedBox(height: 10),
              _DialogField(label: 'Subtitle', controller: _subtitleCtrl),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _DialogField(
                      label: 'Category',
                      controller: _categoryCtrl,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DialogField(
                      label: 'Instructor',
                      controller: _instructorCtrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<CourseType>(
                      initialValue: _type,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: CourseType.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _type = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<CourseLevel>(
                      initialValue: _level,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Level'),
                      items: CourseLevel.values
                          .map(
                            (l) => DropdownMenuItem(
                              value: l,
                              child: Text(l.label),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _level = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _DialogField(
                      label: 'Price (₹)',
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DialogField(
                      label: 'Lessons',
                      controller: _lessonsCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DialogField(
                      label: 'Duration',
                      controller: _durationCtrl,
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.red.shade700,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (isEdit)
                      TextButton.icon(
                        onPressed: () => Navigator.pop(
                          context,
                          const _CourseEditorResult(deleted: true),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                        ),
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 18),
                        label: const Text('Delete'),
                      )
                    else
                      const SizedBox.shrink(),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.navy,
                            foregroundColor: Colors.white,
                          ),
                          child:
                              Text(isEdit ? 'Save Changes' : 'Create Course'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  const _DialogField({
    required this.label,
    required this.controller,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label),
    );
  }
}
