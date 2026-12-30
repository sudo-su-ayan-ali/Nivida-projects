import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/theme/app_theme.dart';

/// Interactive 3D perspective renderer for AI-generated educational models.
/// Supports mouse/touch 360° camera orbit, zoom, interactive parameter sliders,
/// object highlighting, and step-by-step playback.
class Interactive3DViewer extends StatefulWidget {
  final Ai3dModel model;
  final double height;

  const Interactive3DViewer({
    super.key,
    required this.model,
    this.height = 460,
  });

  @override
  State<Interactive3DViewer> createState() => _Interactive3DViewerState();
}

class _Interactive3DViewerState extends State<Interactive3DViewer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  double _yaw = -0.45;
  double _pitch = 0.35;
  double _zoom = 1.0;
  double _baseZoom = 1.0;
  bool _playing = true;
  bool _showFieldLines = true;
  bool _showLabels = true;
  int _activeStepIndex = 0;
  late double _primaryParam;
  late double _secondaryParam;
  Timer? _autoStepTimer;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
    _syncFromModel();
  }

  @override
  void didUpdateWidget(covariant Interactive3DViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model.id != widget.model.id) {
      _syncFromModel();
    }
  }

  void _syncFromModel() {
    _primaryParam = widget.model.primaryParamDefault.clamp(
      widget.model.primaryParamMin,
      widget.model.primaryParamMax,
    );
    _secondaryParam = widget.model.secondaryParamDefault.clamp(
      widget.model.secondaryParamMin,
      widget.model.secondaryParamMax,
    );
    _activeStepIndex = 0;
  }

  @override
  void dispose() {
    _autoStepTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  void _selectStep(int index) {
    if (widget.model.steps.isEmpty) return;
    final clamped = index.clamp(0, widget.model.steps.length - 1);
    final step = widget.model.steps[clamped];
    setState(() {
      _activeStepIndex = clamped;
      _primaryParam = step.primaryParamValue.clamp(
        widget.model.primaryParamMin,
        widget.model.primaryParamMax,
      );
      _secondaryParam = step.secondaryParamValue.clamp(
        widget.model.secondaryParamMin,
        widget.model.secondaryParamMax,
      );
    });
  }

  void _toggleAutoPlaySteps() {
    if (_autoStepTimer != null) {
      _autoStepTimer?.cancel();
      _autoStepTimer = null;
      setState(() {});
      return;
    }
    if (widget.model.steps.isEmpty) return;
    _autoStepTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_activeStepIndex + 1) % widget.model.steps.length;
      _selectStep(next);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.model.steps;
    final currentStep = steps.isNotEmpty
        ? steps[_activeStepIndex.clamp(0, steps.length - 1)]
        : null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final isCompact = maxW < 520;
        final effectiveHeight = isCompact
            ? math.min(widget.height, (maxW * 0.72).clamp(210.0, 290.0))
            : widget.height;

        final toolbarButtons = Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _iconBtn(
              icon:
                  _showFieldLines ? Icons.waves_rounded : Icons.waves_outlined,
              tooltip: 'Toggle Field Lines',
              active: _showFieldLines,
              onTap: () => setState(() => _showFieldLines = !_showFieldLines),
            ),
            _iconBtn(
              icon:
                  _showLabels ? Icons.label_rounded : Icons.label_off_outlined,
              tooltip: 'Toggle 3D Labels',
              active: _showLabels,
              onTap: () => setState(() => _showLabels = !_showLabels),
            ),
            _iconBtn(
              icon: Icons.zoom_in_rounded,
              tooltip: 'Zoom In',
              onTap: () =>
                  setState(() => _zoom = (_zoom + 0.15).clamp(0.6, 2.0)),
            ),
            _iconBtn(
              icon: Icons.zoom_out_rounded,
              tooltip: 'Zoom Out',
              onTap: () =>
                  setState(() => _zoom = (_zoom - 0.15).clamp(0.6, 2.0)),
            ),
            _iconBtn(
              icon: Icons.center_focus_strong_rounded,
              tooltip: 'Reset Camera',
              onTap: () => setState(() {
                _yaw = -0.45;
                _pitch = 0.35;
                _zoom = 1.0;
              }),
            ),
          ],
        );

        final badge = Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.periwinkle.withAlpha(35),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.view_in_ar_rounded,
                size: 13,
                color: AppTheme.periwinkle,
              ),
              const SizedBox(width: 5),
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
        );

        final playButton = IconButton(
          onPressed: () {
            setState(() => _playing = !_playing);
            if (_playing) {
              _anim.repeat();
            } else {
              _anim.stop();
            }
          },
          icon: Icon(
            _playing
                ? Icons.pause_circle_filled_rounded
                : Icons.play_circle_filled_rounded,
            color: AppTheme.emerald,
            size: 30,
          ),
          tooltip: _playing ? 'Pause 3D Motion' : 'Play 3D Motion',
        );

        final slider1 = _paramSlider(
          label: widget.model.primaryParamLabel,
          value: _primaryParam,
          min: widget.model.primaryParamMin,
          max: widget.model.primaryParamMax,
          onChanged: (v) => setState(() => _primaryParam = v),
        );

        final slider2 = _paramSlider(
          label: widget.model.secondaryParamLabel,
          value: _secondaryParam,
          min: widget.model.secondaryParamMin,
          max: widget.model.secondaryParamMax,
          onChanged: (v) => setState(() => _secondaryParam = v),
        );

        return Container(
          decoration: BoxDecoration(
            color: const Color(0xFF0B1120),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withAlpha(24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar (responsive single-row on desktop, two-row on mobile)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 12 : 14,
                  vertical: 10,
                ),
                color: const Color(0xFF111827),
                child: isCompact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              badge,
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  widget.model.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: toolbarButtons,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          badge,
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.model.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          toolbarButtons,
                        ],
                      ),
              ),

              // 3D Viewport (drag to rotate, scroll or pinch to zoom)
              SizedBox(
                height: effectiveHeight,
                child: Listener(
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent) {
                      setState(() {
                        _zoom = (_zoom - event.scrollDelta.dy * 0.001)
                            .clamp(0.6, 2.0);
                      });
                    }
                  },
                  child: GestureDetector(
                    onScaleStart: (_) => _baseZoom = _zoom,
                    onScaleUpdate: (details) {
                      setState(() {
                        if (details.pointerCount >= 2) {
                          _zoom = (_baseZoom * details.scale).clamp(0.6, 2.0);
                        } else {
                          _yaw += details.focalPointDelta.dx * 0.01;
                          _pitch = (_pitch + details.focalPointDelta.dy * 0.01)
                              .clamp(-1.2, 1.2);
                        }
                      });
                    },
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: AnimatedBuilder(
                            animation: _anim,
                            builder: (ctx, _) {
                              return CustomPaint(
                                painter: _Scene3DPainter(
                                  model: widget.model,
                                  t: _playing ? _anim.value : 0.25,
                                  yaw: _yaw,
                                  pitch: _pitch,
                                  zoom: _zoom,
                                  primaryParam: _primaryParam,
                                  secondaryParam: _secondaryParam,
                                  showFieldLines: _showFieldLines,
                                  showLabels: _showLabels,
                                  highlightId: currentStep?.highlightId,
                                ),
                              );
                            },
                          ),
                        ),
                        Positioned(
                          top: 10,
                          left: 10,
                          right: 10,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withAlpha(140),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withAlpha(24),
                                  ),
                                ),
                                child: Text(
                                  isCompact
                                      ? 'Drag to rotate • Pinch to zoom'
                                      : 'Drag with mouse to rotate 3D • Scroll to zoom',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: isCompact ? 10 : 10.5,
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.navy.withAlpha(210),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: AppTheme.periwinkle.withAlpha(80),
                                  ),
                                ),
                                child: Text(
                                  widget.model.formula,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: isCompact ? 10 : 11,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.periwinkle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Interactive Parameter Controls (side-by-side desktop, stacked mobile)
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                color: const Color(0xFF111827),
                child: isCompact
                    ? Column(
                        children: [
                          Row(
                            children: [
                              playButton,
                              Expanded(child: slider1),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 10),
                            child: slider2,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          playButton,
                          Expanded(child: slider1),
                          const SizedBox(width: 12),
                          Expanded(child: slider2),
                        ],
                      ),
              ),

              // Step-by-Step Working Guide
              if (currentStep != null)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161F33),
                    border: Border(
                      top: BorderSide(color: Colors.white.withAlpha(18)),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            'Step-by-Step Working',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.periwinkle,
                              letterSpacing: 0.4,
                            ),
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: List.generate(steps.length, (i) {
                              final active = i == _activeStepIndex;
                              return InkWell(
                                onTap: () => _selectStep(i),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppTheme.periwinkle
                                        : Colors.white.withAlpha(18),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color:
                                          active ? AppTheme.navy : Colors.white70,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currentStep.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: isCompact ? 13.5 : 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currentStep.description,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: isCompact ? 12 : 12.5,
                          color: Colors.white70,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _activeStepIndex > 0
                                ? () => _selectStep(_activeStepIndex - 1)
                                : null,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: Colors.white.withAlpha(45)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                            icon: const Icon(Icons.arrow_back_rounded, size: 14),
                            label: const Text('Prev Step'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _toggleAutoPlaySteps,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _autoStepTimer != null
                                  ? AppTheme.amber
                                  : AppTheme.emerald,
                              side: BorderSide(
                                color: (_autoStepTimer != null
                                        ? AppTheme.amber
                                        : AppTheme.emerald)
                                    .withAlpha(120),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                            icon: Icon(
                              _autoStepTimer != null
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                              size: 14,
                            ),
                            label: Text(
                              _autoStepTimer != null
                                  ? 'Stop Walkthrough'
                                  : 'Auto Walkthrough',
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _activeStepIndex < steps.length - 1
                                ? () => _selectStep(_activeStepIndex + 1)
                                : () => _selectStep(0),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.periwinkle,
                              foregroundColor: AppTheme.navy,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon:
                                const Icon(Icons.arrow_forward_rounded, size: 14),
                            label: Text(
                              _activeStepIndex < steps.length - 1
                                  ? 'Next Step'
                                  : 'Restart',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _iconBtn({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: active
                ? AppTheme.periwinkle.withAlpha(45)
                : Colors.white.withAlpha(14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 16,
            color: active ? AppTheme.periwinkle : Colors.white70,
          ),
        ),
      ),
    );
  }

  Widget _paramSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    final safeMax = max <= min ? min + 1.0 : max;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.white70,
                ),
              ),
            ),
            Text(
              value.toStringAsFixed(1),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppTheme.periwinkle,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 3.5,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            activeTrackColor: AppTheme.periwinkle,
            inactiveTrackColor: Colors.white.withAlpha(35),
            thumbColor: Colors.white,
          ),
          child: Slider(
            value: value.clamp(min, safeMax),
            min: min,
            max: safeMax,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _Vec3 {
  final double x;
  final double y;
  final double z;
  const _Vec3(this.x, this.y, this.z);
}

class _ProjPt {
  final Offset offset;
  final double depth;
  const _ProjPt(this.offset, this.depth);
}

class _Scene3DPainter extends CustomPainter {
  final Ai3dModel model;
  final double t;
  final double yaw;
  final double pitch;
  final double zoom;
  final double primaryParam;
  final double secondaryParam;
  final bool showFieldLines;
  final bool showLabels;
  final String? highlightId;

  _Scene3DPainter({
    required this.model,
    required this.t,
    required this.yaw,
    required this.pitch,
    required this.zoom,
    required this.primaryParam,
    required this.secondaryParam,
    required this.showFieldLines,
    required this.showLabels,
    this.highlightId,
  });

  _ProjPt _project(_Vec3 p, Size size) {
    final cy = math.cos(yaw);
    final sy = math.sin(yaw);
    final cp = math.cos(pitch);
    final sp = math.sin(pitch);

    // Rotate around Y (yaw)
    final x1 = p.x * cy - p.z * sy;
    final z1 = p.x * sy + p.z * cy;
    final y1 = p.y;

    // Rotate around X (pitch)
    final y2 = y1 * cp - z1 * sp;
    final z2 = y1 * sp + z1 * cp;
    final x2 = x1;

    const cameraDist = 5.2;
    final denom = (cameraDist - z2).clamp(1.2, 20.0);
    final isCompact = size.width < 420;
    final baseFactor = math.min(
      size.width * (isCompact ? 0.25 : 0.30),
      size.height * (isCompact ? 0.33 : 0.34),
    );
    final scale = (baseFactor * zoom) / (denom / 4.0);

    return _ProjPt(
      Offset(size.width / 2 + x2 * scale, size.height / 2 - y2 * scale),
      z2,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // 3D Floor Grid
    final gridPaint = Paint()
      ..color = Colors.white.withAlpha(22)
      ..strokeWidth = 1;
    for (double g = -2.0; g <= 2.0; g += 0.5) {
      final a = _project(_Vec3(g, -1.0, -2.0), size);
      final b = _project(_Vec3(g, -1.0, 2.0), size);
      canvas.drawLine(a.offset, b.offset, gridPaint);

      final c = _project(_Vec3(-2.0, -1.0, g), size);
      final d = _project(_Vec3(2.0, -1.0, g), size);
      canvas.drawLine(c.offset, d.offset, gridPaint);
    }

    // 3D Axis triad in bottom-left
    _drawAxisTriad(canvas, size);

    // Sort objects back-to-front by projected depth
    final sorted = List<Ai3dObject>.from(model.objects)
      ..sort((a, b) {
        final pa = _project(_effectivePos(a), size);
        final pb = _project(_effectivePos(b), size);
        return pa.depth.compareTo(pb.depth);
      });

    for (final obj in sorted) {
      if (obj.kind == 'field_lines' && !showFieldLines) continue;
      final pos = _effectivePos(obj);
      final isHighlighted = highlightId != null && highlightId == obj.id;
      _drawObject(canvas, size, obj, pos, isHighlighted);
    }
  }

  _Vec3 _effectivePos(Ai3dObject obj) {
    if (obj.kind == 'magnet' ||
        (model.preset == 'electromagnetic_induction' && obj.kind == 'field_lines')) {
      final osc = math.sin(t * 2 * math.pi) * 0.35;
      return _Vec3(primaryParam + osc, obj.y, obj.z);
    }
    if (obj.motion == 'oscillate_x') {
      return _Vec3(obj.x + math.sin(t * 2 * math.pi) * 0.35, obj.y, obj.z);
    }
    if (obj.motion == 'pulse') {
      return _Vec3(obj.x, obj.y + math.sin(t * 2 * math.pi) * 0.05, obj.z);
    }
    return _Vec3(obj.x, obj.y, obj.z);
  }

  void _drawAxisTriad(Canvas canvas, Size size) {
    const origin = _Vec3(-1.7, -0.95, 1.4);
    final o = _project(origin, size).offset;
    final ax = _project(const _Vec3(-1.35, -0.95, 1.4), size).offset;
    final ay = _project(const _Vec3(-1.7, -0.6, 1.4), size).offset;
    final az = _project(const _Vec3(-1.7, -0.95, 1.75), size).offset;

    canvas.drawLine(o, ax, Paint()..color = AppTheme.rose..strokeWidth = 2);
    canvas.drawLine(o, ay, Paint()..color = AppTheme.emerald..strokeWidth = 2);
    canvas.drawLine(o, az, Paint()..color = AppTheme.cyan..strokeWidth = 2);
  }

  void _drawObject(
    Canvas canvas,
    Size size,
    Ai3dObject obj,
    _Vec3 pos,
    bool isHighlighted,
  ) {
    final center = _project(pos, size);

    if (isHighlighted) {
      final glowRadius = (26 + math.sin(t * 4 * math.pi) * 5) * zoom;
      canvas.drawCircle(
        center.offset,
        glowRadius,
        Paint()..color = AppTheme.amber.withAlpha(55),
      );
    }

    switch (obj.kind) {
      case 'coil':
        _draw3dCoil(canvas, size, pos, obj);
        break;
      case 'magnet':
        _draw3dMagnet(canvas, size, pos, obj);
        break;
      case 'field_lines':
        _draw3dFieldLines(canvas, size, pos, obj);
        break;
      case 'particle_flow':
        _draw3dParticles(canvas, size, pos, obj);
        break;
      case 'ring':
        _draw3dRing(canvas, size, pos, obj);
        break;
      case 'box':
        _draw3dBox(canvas, size, pos, obj);
        break;
      case 'cylinder':
        _draw3dCylinder(canvas, size, pos, obj);
        break;
      case 'arrow':
        _draw3dArrow(canvas, size, pos, obj);
        break;
      case 'sphere':
      default:
        _draw3dSphere(canvas, size, pos, obj);
        break;
    }

    if (showLabels && obj.label.isNotEmpty) {
      final isCompact = size.width < 420;
      final labelPos = _project(_Vec3(pos.x, pos.y + 0.58 * obj.scale, pos.z), size);
      final tp = TextPainter(
        text: TextSpan(
          text: obj.label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: isCompact ? 9.0 : 10.5,
            fontWeight: isHighlighted ? FontWeight.w800 : FontWeight.w600,
            color: isHighlighted ? AppTheme.amber : Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final boxW = tp.width + (isCompact ? 10 : 12);
      final boxH = tp.height + (isCompact ? 4 : 6);
      final clampedX = labelPos.offset.dx
          .clamp(boxW / 2 + 4, math.max(boxW / 2 + 4, size.width - boxW / 2 - 4))
          .toDouble();
      final clampedY = labelPos.offset.dy
          .clamp(boxH / 2 + 34, math.max(boxH / 2 + 34, size.height - boxH / 2 - 4))
          .toDouble();
      final bg = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(clampedX, clampedY),
          width: boxW,
          height: boxH,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        bg,
        Paint()
          ..color = isHighlighted
              ? const Color(0xFF1E293B)
              : Colors.black.withAlpha(150),
      );
      tp.paint(
        canvas,
        Offset(clampedX - tp.width / 2, clampedY - tp.height / 2),
      );
    }
  }

  void _draw3dCoil(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    final turns = model.preset == 'electromagnetic_induction' ||
            model.preset == 'electromagnetism'
        ? secondaryParam.round().clamp(3, 14)
        : 7;
    final radius = 0.42 * obj.scale;
    final length = 1.25 * obj.scale;
    final totalSamples = turns * 20;

    final segments = <({Offset a, Offset b, double depth, bool front})>[];
    _ProjPt? prev;
    for (int i = 0; i <= totalSamples; i++) {
      final frac = i / totalSamples;
      final angle = frac * turns * 2 * math.pi;
      final x = pos.x - length / 2 + frac * length;
      final y = pos.y + radius * math.cos(angle);
      final z = pos.z + radius * math.sin(angle);
      final curr = _project(_Vec3(x, y, z), size);
      if (prev != null) {
        segments.add((
          a: prev.offset,
          b: curr.offset,
          depth: (prev.depth + curr.depth) / 2,
          front: z >= pos.z,
        ));
      }
      prev = curr;
    }

    segments.sort((a, b) => a.depth.compareTo(b.depth));
    for (final s in segments) {
      canvas.drawLine(
        s.a,
        s.b,
        Paint()
          ..color = s.front ? obj.color : obj.color.withAlpha(135)
          ..strokeWidth = (s.front ? 5.0 : 3.2) * zoom
          ..strokeCap = StrokeCap.round,
      );
    }

    // Lead wires up to galvanometer / circuit
    final topL = _project(_Vec3(pos.x - length / 2, pos.y + radius, pos.z), size);
    final topR = _project(_Vec3(pos.x + length / 2, pos.y + radius, pos.z), size);
    final galL = _project(_Vec3(pos.x - 0.15, pos.y + 1.0, pos.z), size);
    final galR = _project(_Vec3(pos.x + 0.15, pos.y + 1.0, pos.z), size);
    final wirePaint = Paint()
      ..color = obj.color.withAlpha(190)
      ..strokeWidth = 2.2 * zoom;
    canvas.drawLine(topL.offset, galL.offset, wirePaint);
    canvas.drawLine(topR.offset, galR.offset, wirePaint);
  }

  void _draw3dMagnet(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    final w = 0.45 * obj.scale;
    final h = 0.18 * obj.scale;
    final d = 0.18 * obj.scale;
    _drawCuboid(canvas, size, _Vec3(pos.x - w / 2, pos.y, pos.z), w / 2, h, d,
        const Color(0xFF2563EB), 'S');
    _drawCuboid(canvas, size, _Vec3(pos.x + w / 2, pos.y, pos.z), w / 2, h, d,
        const Color(0xFFDC2626), 'N');
  }

  void _drawCuboid(
    Canvas canvas,
    Size size,
    _Vec3 c,
    double hx,
    double hy,
    double hz,
    Color baseColor,
    String? faceText,
  ) {
    final pts = [
      _Vec3(c.x - hx, c.y - hy, c.z - hz),
      _Vec3(c.x + hx, c.y - hy, c.z - hz),
      _Vec3(c.x + hx, c.y + hy, c.z - hz),
      _Vec3(c.x - hx, c.y + hy, c.z - hz),
      _Vec3(c.x - hx, c.y - hy, c.z + hz),
      _Vec3(c.x + hx, c.y - hy, c.z + hz),
      _Vec3(c.x + hx, c.y + hy, c.z + hz),
      _Vec3(c.x - hx, c.y + hy, c.z + hz),
    ].map((v) => _project(v, size)).toList();

    final faces = [
      ([0, 1, 2, 3], baseColor.withAlpha(180)),
      ([4, 5, 6, 7], baseColor),
      ([0, 1, 5, 4], baseColor.withAlpha(200)),
      ([2, 3, 7, 6], baseColor.withAlpha(235)),
      ([0, 3, 7, 4], baseColor.withAlpha(190)),
      ([1, 2, 6, 5], baseColor.withAlpha(215)),
    ];

    faces.sort((a, b) {
      final da = a.$1.fold(0.0, (s, i) => s + pts[i].depth) / 4;
      final db = b.$1.fold(0.0, (s, i) => s + pts[i].depth) / 4;
      return da.compareTo(db);
    });

    for (final f in faces) {
      final path = Path()..moveTo(pts[f.$1[0]].offset.dx, pts[f.$1[0]].offset.dy);
      for (int i = 1; i < 4; i++) {
        path.lineTo(pts[f.$1[i]].offset.dx, pts[f.$1[i]].offset.dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = f.$2);
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withAlpha(65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    if (faceText != null) {
      final center = _project(c, size).offset;
      final tp = TextPainter(
        text: TextSpan(
          text: faceText,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12 * zoom,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
    }
  }

  void _draw3dFieldLines(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    final intensity = (primaryParam.abs() + 1.5).clamp(1.0, 4.0);
    final loopPaint = Paint()
      ..color = obj.color.withAlpha((100 + intensity * 25).round().clamp(90, 220))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * zoom;

    for (final planeAngle in [0.0, math.pi / 3, -math.pi / 3]) {
      for (final rScale in [0.55, 0.9]) {
        final path = Path();
        for (int i = 0; i <= 36; i++) {
          final a = (i / 36) * 2 * math.pi;
          final lx = math.cos(a) * 0.95 * obj.scale * rScale;
          final ly = math.sin(a) * 0.55 * obj.scale * rScale;
          final ry = ly * math.cos(planeAngle);
          final rz = ly * math.sin(planeAngle);
          final p = _project(_Vec3(pos.x + lx, pos.y + ry, pos.z + rz), size);
          if (i == 0) {
            path.moveTo(p.offset.dx, p.offset.dy);
          } else {
            path.lineTo(p.offset.dx, p.offset.dy);
          }
        }
        canvas.drawPath(path, loopPaint);
      }
    }
  }

  void _draw3dParticles(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    final speedFactor = model.preset == 'electromagnetic_induction'
        ? (1.5 - (primaryParam.abs() * 0.5)).clamp(0.4, 2.5)
        : secondaryParam.clamp(0.4, 3.0);
    final count = 10;
    for (int i = 0; i < count; i++) {
      final phase = ((t * speedFactor + i / count) % 1.0) * 2 * math.pi;
      final r = 0.45 * obj.scale;
      final lx = pos.x + math.cos(phase) * r * 1.1;
      final ly = pos.y + math.sin(phase) * r * 0.7;
      final lz = pos.z + math.sin(phase * 2) * r * 0.4;
      final p = _project(_Vec3(lx, ly, lz), size);
      canvas.drawCircle(
        p.offset,
        5.5 * zoom,
        Paint()..color = obj.color.withAlpha(90),
      );
      canvas.drawCircle(
        p.offset,
        3.2 * zoom,
        Paint()..color = obj.color,
      );
    }
  }

  void _draw3dRing(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    final tilt = obj.id.contains('2') ? 0.65 : 0.15;
    final r = 0.75 * obj.scale;
    final path = Path();
    for (int i = 0; i <= 48; i++) {
      final a = (i / 48) * 2 * math.pi;
      final lx = math.cos(a) * r;
      final lz = math.sin(a) * r;
      final ly = lz * math.sin(tilt);
      final p = _project(_Vec3(pos.x + lx, pos.y + ly, pos.z + lz * math.cos(tilt)), size);
      if (i == 0) {
        path.moveTo(p.offset.dx, p.offset.dy);
      } else {
        path.lineTo(p.offset.dx, p.offset.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = obj.color.withAlpha(200)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * zoom,
    );
  }

  void _draw3dBox(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    _drawCuboid(
      canvas,
      size,
      pos,
      0.24 * obj.scale,
      0.2 * obj.scale,
      0.16 * obj.scale,
      obj.color,
      null,
    );
  }

  void _draw3dCylinder(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    _drawCuboid(
      canvas,
      size,
      pos,
      0.55 * obj.scale,
      0.16 * obj.scale,
      0.16 * obj.scale,
      obj.color,
      null,
    );
  }

  void _draw3dArrow(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    final len = (0.4 + primaryParam * 0.05) * obj.scale;
    final a = _project(_Vec3(pos.x - len / 2, pos.y, pos.z), size).offset;
    final b = _project(_Vec3(pos.x + len / 2, pos.y, pos.z), size).offset;
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = obj.color
        ..strokeWidth = 4 * zoom
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(b, 5 * zoom, Paint()..color = obj.color);
  }

  void _draw3dSphere(Canvas canvas, Size size, _Vec3 pos, Ai3dObject obj) {
    final p = _project(pos, size);
    final r = (22.0 + (obj.motion == 'pulse' ? math.sin(t * 2 * math.pi) * 3 : 0)) *
        obj.scale *
        zoom;
    canvas.drawCircle(
      p.offset,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          colors: [Colors.white, obj.color, obj.color.withAlpha(180)],
        ).createShader(Rect.fromCircle(center: p.offset, radius: r)),
    );
  }

  @override
  bool shouldRepaint(covariant _Scene3DPainter oldDelegate) =>
      t != oldDelegate.t ||
      yaw != oldDelegate.yaw ||
      pitch != oldDelegate.pitch ||
      zoom != oldDelegate.zoom ||
      primaryParam != oldDelegate.primaryParam ||
      secondaryParam != oldDelegate.secondaryParam ||
      showFieldLines != oldDelegate.showFieldLines ||
      showLabels != oldDelegate.showLabels ||
      highlightId != oldDelegate.highlightId;
}
