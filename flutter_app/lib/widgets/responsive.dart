import 'package:flutter/material.dart';

/// ============================================================
/// Responsive Layout System for ShikshaHub
/// ============================================================
/// Centralized max-width constraints and responsive helpers.
/// Applied across all screens to prevent content stretching
/// on large desktop viewports.
///
/// Usage:
///   MaxWidthBox(child: myContent)
///   MaxWidthBox(maxWidth: 1100, child: myContent)
///   SliverToBoxAdapter(child: MaxWidthBox(child: _buildSection()))
/// ============================================================

class AppBreakpoints {
  AppBreakpoints._();

  /// Mobile: phones in portrait
  static const double mobile = 600;

  /// Tablet: small tablets / large phones landscape
  static const double tablet = 768;

  /// Desktop: laptops / small desktops
  static const double desktop = 1024;

  /// Large desktop: full HD monitors
  static const double largeDesktop = 1440;

  // === Max content widths per screen type ===

  /// Marketing pages (landing) — slightly wider for hero impact
  static const double landingMax = 1200;

  /// Admin dashboards (super, master, coordinator, student)
  static const double dashboardMax = 1100;

  /// Course player — needs more width for canvas + side panel
  static const double playerMax = 1400;

  /// Forms inside modals/sheets
  static const double formMax = 520;

  /// Bottom sheets (checkout, login, etc.)
  static const double sheetMax = 480;
}

/// Checks if the current viewport is mobile width (< 600px).
bool isMobile(BuildContext context) =>
    MediaQuery.of(context).size.width < AppBreakpoints.mobile;

/// Checks if the current viewport is tablet width (600–1024px).
bool isTablet(BuildContext context) {
  final w = MediaQuery.of(context).size.width;
  return w >= AppBreakpoints.mobile && w < AppBreakpoints.desktop;
}

/// Checks if the current viewport is desktop width (>= 1024px).
bool isDesktop(BuildContext context) =>
    MediaQuery.of(context).size.width >= AppBreakpoints.desktop;

/// A centered container that caps its child's width and centers it
/// horizontally. Use this to wrap page sections so they don't stretch
/// to the full browser width on large monitors.
///
/// Example:
/// ```dart
/// SliverToBoxAdapter(child: MaxWidthBox(child: _buildHeader()))
/// ```
class MaxWidthBox extends StatelessWidget {
  /// Maximum width the content will grow to. Defaults to [AppBreakpoints.dashboardMax].
  final double maxWidth;

  /// Horizontal padding applied inside the max-width constraint.
  final double horizontalPadding;

  /// The content to constrain.
  final Widget child;

  const MaxWidthBox({
    super.key,
    this.maxWidth = AppBreakpoints.dashboardMax,
    this.horizontalPadding = 0,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: horizontalPadding > 0
            ? Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: child,
              )
            : child,
      ),
    );
  }
}

/// A sliver wrapper that constrains its child to a max width and centers it.
/// Use this inside `CustomScrollView.slivers` to keep sliver content
/// from stretching on wide screens.
///
/// Example:
/// ```dart
/// MaxWidthSliver(child: _buildHeader())
/// ```
class MaxWidthSliver extends StatelessWidget {
  final double maxWidth;
  final Widget child;

  const MaxWidthSliver({
    super.key,
    this.maxWidth = AppBreakpoints.dashboardMax,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: MaxWidthBox(maxWidth: maxWidth, child: child),
    );
  }
}

/// Wraps each item in a sliver list with a max-width constraint.
/// Use as the `itemBuilder` wrapper inside `SliverList` or `SliverList.separated`.
///
/// Example:
/// ```dart
/// SliverList.separated(
///   itemCount: items.length,
///   separatorBuilder: (_, __) => const SizedBox(height: 12),
///   itemBuilder: (ctx, i) => constrainedListItem(items[i]),
/// )
/// ```
Widget constrainedListItem(
  Widget child, {
  double maxWidth = AppBreakpoints.dashboardMax,
  double horizontalPadding = 20,
}) {
  return MaxWidthBox(
    maxWidth: maxWidth,
    horizontalPadding: horizontalPadding,
    child: child,
  );
}

/// A builder that gives you the available width after max-width constraint
/// is applied. Useful for computing grid column counts or card widths
/// inside a constrained container.
class ResponsiveBuilder extends StatelessWidget {
  final double maxWidth;
  final Widget Function(BuildContext context, double availableWidth) builder;

  const ResponsiveBuilder({
    super.key,
    this.maxWidth = AppBreakpoints.dashboardMax,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: LayoutBuilder(
          builder: (context, constraints) => builder(context, constraints.maxWidth),
        ),
      ),
    );
  }
}

/// Returns a [ButtonStyle] for action buttons that should be content-sized
/// on desktop but can optionally stretch full-width on mobile.
///
/// Set [fullWidthOnMobile] to true for primary form-submit buttons that
/// should fill the width on narrow screens.
ButtonStyle responsiveButtonStyle({
  BuildContext? context,
  bool fullWidthOnMobile = false,
  Color? backgroundColor,
  Color? foregroundColor,
  double horizontalPadding = 22,
  double verticalPadding = 13,
}) {
  final isWide = context != null && MediaQuery.of(context).size.width >= AppBreakpoints.mobile;
  return ElevatedButton.styleFrom(
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    elevation: 0,
    padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: verticalPadding),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    // On desktop: no minimum size (content-sized). On mobile with fullWidthOnMobile: stretch.
    minimumSize: (!isWide && fullWidthOnMobile)
        ? const Size.fromHeight(48)
        : const Size(0, 0),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  );
}
