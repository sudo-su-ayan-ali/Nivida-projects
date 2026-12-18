import 'package:flutter/material.dart';

/// Shimmer loading placeholder for loading skeletons.
class YatraShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const YatraShimmer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8.0,
  });

  @override
  State<YatraShimmer> createState() => _YatraShimmerState();
}

class _YatraShimmerState extends State<YatraShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: [
                  (_controller.value - 0.3).clamp(0.0, 1.0),
                  _controller.value.clamp(0.0, 1.0),
                  (_controller.value + 0.3).clamp(0.0, 1.0),
                ],
                colors: const [
                  Color(0xFFE5E0D8),
                  Color(0xFFF7F5F0),
                  Color(0xFFE5E0D8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
