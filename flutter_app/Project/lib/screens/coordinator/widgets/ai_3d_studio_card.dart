import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/interactive_3d_viewer.dart';

/// Coordinator prompt studio inside Course Detail to generate, preview,
/// and publish interactive 3D models for students.
class Ai3dStudioCard extends StatefulWidget {
  final AssignedCourse course;
  final void Function(String message) onNotify;

  const Ai3dStudioCard({
    super.key,
    required this.course,
    required this.onNotify,
  });

  @override
  State<Ai3dStudioCard> createState() => _Ai3dStudioCardState();
}

class _Ai3dStudioCardState extends State<Ai3dStudioCard> {
  final _promptCtrl = TextEditingController();
  bool _generating = false;
  bool _publishing = false;
  Ai3dModel? _draftModel;
  List<Ai3dModel> _publishedModels = [];
  String? _loadedCourseId;

  static const _suggestions = [
    'Electromagnetic induction with moving magnet and coil step by step',
    'Electromagnetism and solenoid magnetic field lines',
    '3D atomic orbitals and electron energy shells',
  ];

  @override
  void initState() {
    super.initState();
    _loadPublished();
  }

  @override
  void didUpdateWidget(covariant Ai3dStudioCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.course.id != widget.course.id) {
      _draftModel = null;
      _loadPublished();
    }
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPublished() async {
    _loadedCourseId = widget.course.id;
    final list = await PersistenceRepository().fetchAi3dModels(
      courseCode: widget.course.id,
      courseTitle: widget.course.title,
    );
    if (mounted && _loadedCourseId == widget.course.id) {
      setState(() => _publishedModels = list);
    }
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) {
      widget.onNotify('Enter a topic prompt first (e.g. Electromagnetic induction).');
      return;
    }
    setState(() => _generating = true);
    try {
      final model = await PersistenceRepository().generateAi3dModel(
        courseIdOrTitle: widget.course.id,
        courseTitle: widget.course.title,
        category: widget.course.category,
        prompt: prompt,
      );
      if (mounted) {
        setState(() => _draftModel = model);
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Future<void> _publishDraft() async {
    final draft = _draftModel;
    if (draft == null || _publishing) return;
    setState(() => _publishing = true);
    try {
      await PersistenceRepository().saveAi3dModel(
        courseTitle: widget.course.title,
        model: draft,
      );
      await _loadPublished();
      if (mounted) {
        setState(() {
          _draftModel = null;
          _promptCtrl.clear();
        });
        widget.onNotify(
          'Published "${draft.title}" 3D interactive model to students!',
        );
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  void _openPreviewDialog(Ai3dModel model) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Interactive3DViewer(model: model, height: 340),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close Preview'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.periwinkle.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.violetBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.view_in_ar_rounded,
                  color: AppTheme.violetFg,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI 3D Interactive Model Generator',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      'Prompt AI to create an interactive 3D diagram with step-by-step mouse controls for students',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _suggestions.map((s) {
              return ActionChip(
                label: Text(
                  s,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.navy,
                  ),
                ),
                backgroundColor: AppTheme.lavender.withAlpha(90),
                side: BorderSide.none,
                onPressed: () {
                  _promptCtrl.text = s;
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _promptCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText:
                  'Describe a topic to animate in 3D (e.g., Electromagnetic induction with magnet, coil, flux lines & current step by step)...',
              hintStyle: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.muted,
              ),
              filled: true,
              fillColor: AppTheme.cream,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppTheme.ink.withAlpha(20)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _generating ? null : _generate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.navy,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                icon: _generating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(
                  _generating ? 'Generating 3D Model...' : 'Generate 3D Model',
                ),
              ),
              if (_draftModel != null)
                ElevatedButton.icon(
                  onPressed: _publishing ? null : _publishDraft,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.emerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.publish_rounded, size: 18),
                  label: Text(
                    _publishing ? 'Publishing...' : 'Publish to Students',
                  ),
                ),
            ],
          ),
          if (_draftModel != null) ...[
            const SizedBox(height: 16),
            Interactive3DViewer(model: _draftModel!, height: 340),
          ],
          if (_publishedModels.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Published 3D Models (${_publishedModels.length})',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            ..._publishedModels.map((m) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.cream,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.ink.withAlpha(12)),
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
                            m.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.ink,
                            ),
                          ),
                          Text(
                            '${m.steps.length} interactive steps · ${m.formula}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _openPreviewDialog(m),
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: const Text('Preview 3D'),
                    ),
                    IconButton(
                      tooltip: 'Delete 3D Model',
                      onPressed: () async {
                        await PersistenceRepository().deleteAi3dModel(
                          modelId: m.id,
                          courseCode: widget.course.id,
                          courseTitle: widget.course.title,
                        );
                        await _loadPublished();
                      },
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: AppTheme.rose,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
