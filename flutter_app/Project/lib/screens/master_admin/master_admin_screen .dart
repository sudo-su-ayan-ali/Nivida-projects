import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'widgets/invite_coordinator_sheet.dart';
import 'widgets/master_admin_components.dart';
import 'widgets/master_admin_sidebar.dart';
import 'widgets/master_admin_top_bar.dart';
import 'widgets/master_analytics_section.dart';
import 'widgets/master_coordinators_section.dart';
import 'widgets/master_courses_section.dart';
import 'widgets/master_dashboard_section.dart';
import 'widgets/master_help_section.dart';
import 'widgets/master_settings_section.dart';

export 'widgets/master_admin_components.dart' show MasterAdminSection;

/// Redesigned multi-tab Master Admin Dashboard preserving course catalog CRUD,
/// coordinator login/password provisioning, payouts, financial charts,
/// organization settings, and help documentation.
class MasterAdminScreen extends StatefulWidget {
  final NavigationStore app;
  const MasterAdminScreen({super.key, required this.app});

  @override
  State<MasterAdminScreen> createState() => _MasterAdminScreenState();
}

class _MasterAdminScreenState extends State<MasterAdminScreen> {
  MasterAdminSection _activeSection = MasterAdminSection.dashboard;
  bool _sidebarCollapsed = false;
  CourseType? _courseFilter;
  final ScrollController _scrollController = ScrollController();

  static const List<double> _monthlyRevenue = [
    32000.0,
    38000.0,
    41000.0,
    45000.0,
    52000.0,
    58000.0,
    55000.0,
    68000.0,
    74000.0,
    71000.0,
    82000.0,
    91000.0,
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectSection(MasterAdminSection section) {
    setState(() => _activeSection = section);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.emerald,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }

  void _openInviteModal() {
    showInviteCoordinatorModal(
      context,
      onSent: () => _showSnack('Coordinator login created securely!'),
    );
  }

  Widget _buildActiveSection() {
    switch (_activeSection) {
      case MasterAdminSection.dashboard:
        return MasterDashboardSection(
          monthlyRevenue: _monthlyRevenue,
          onInviteCoordinator: _openInviteModal,
          onOpenCourses: () => _selectSection(MasterAdminSection.courses),
          onOpenAnalytics: () => _selectSection(MasterAdminSection.analytics),
        );
      case MasterAdminSection.courses:
        return MasterCoursesSection(
          selectedFilter: _courseFilter,
          onFilterChanged: (filter) => setState(() => _courseFilter = filter),
        );
      case MasterAdminSection.coordinators:
        return MasterCoordinatorsSection(
          onInviteCoordinator: _openInviteModal,
          onProcessPayout: (coordinator) =>
              _showSnack('Payout processed for ${coordinator.name}'),
        );
      case MasterAdminSection.analytics:
        return const MasterAnalyticsSection();
      case MasterAdminSection.settings:
        return const MasterSettingsSection();
      case MasterAdminSection.help:
        return const MasterHelpSection();
    }
  }

  Widget _buildScrollBody({required double horizontalPadding}) {
    return Container(
      color: AppTheme.cream,
      child: SingleChildScrollView(
        controller: _scrollController,
        child: MaxWidthBox(
          maxWidth: AppBreakpoints.dashboardMax,
          horizontalPadding: horizontalPadding,
          child: Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 36),
            child: _buildActiveSection(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < AppBreakpoints.tablet;

        if (isMobile) {
          final navSections = MasterAdminSection.values.take(5).toList();
          final helpActive = _activeSection == MasterAdminSection.help;
          final mobileIndex = _activeSection.index < navSections.length
              ? _activeSection.index
              : 0;

          return Scaffold(
            backgroundColor: AppTheme.cream,
            drawer: MasterAdminSidebar(
              activeSection: _activeSection,
              isCollapsed: _sidebarCollapsed,
              isMobile: true,
              onSelectSection: _selectSection,
              onToggleCollapse: (v) => setState(() => _sidebarCollapsed = v),
              onLogout: widget.app.goLanding,
            ),
            appBar: MasterAdminMobileAppBar(
              title: _activeSection.label,
              app: widget.app,
              helpActive: helpActive,
              onOpenHelp: () => _selectSection(MasterAdminSection.help),
            ),
            body: SafeArea(child: _buildScrollBody(horizontalPadding: 16)),
            bottomNavigationBar: NavigationBar(
              backgroundColor: Colors.white,
              elevation: 0,
              selectedIndex: mobileIndex,
              indicatorColor:
                  helpActive ? Colors.transparent : AppTheme.lavender,
              onDestinationSelected: (idx) => _selectSection(navSections[idx]),
              destinations: [
                for (final section in navSections)
                  NavigationDestination(
                    icon: Icon(section.icon),
                    selectedIcon: Icon(
                      helpActive ? section.icon : section.activeIcon,
                    ),
                    label: section.mobileLabel,
                  ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppTheme.cream,
          body: SafeArea(
            child: Row(
              children: [
                MasterAdminSidebar(
                  activeSection: _activeSection,
                  isCollapsed: _sidebarCollapsed,
                  isMobile: false,
                  onSelectSection: _selectSection,
                  onToggleCollapse: (v) =>
                      setState(() => _sidebarCollapsed = v),
                  onLogout: widget.app.goLanding,
                ),
                Expanded(
                  child: Column(
                    children: [
                      MasterAdminDesktopTopBar(
                        eyebrow: _activeSection.eyebrow,
                        subtitle: _activeSection.subtitle,
                        app: widget.app,
                      ),
                      Expanded(child: _buildScrollBody(horizontalPadding: 28)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
