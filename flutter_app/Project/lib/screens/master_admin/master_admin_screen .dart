import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'widgets/invite_coordinator_sheet.dart';
import 'widgets/master_admin_sidebar.dart';
import 'widgets/master_admin_top_bar.dart';
import 'widgets/master_analytics_section.dart';
import 'widgets/master_coordinators_section.dart';
import 'widgets/master_courses_section.dart';
import 'widgets/master_dashboard_section.dart';
import 'widgets/master_help_section.dart';
import 'widgets/master_settings_section.dart';

enum MasterAdminSection {
  dashboard,
  courses,
  coordinators,
  analytics,
  settings,
  help,
}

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

  String get _sectionTitle => switch (_activeSection) {
        MasterAdminSection.dashboard => 'Dashboard',
        MasterAdminSection.courses => 'Courses',
        MasterAdminSection.coordinators => 'Coordinators',
        MasterAdminSection.analytics => 'Analytics',
        MasterAdminSection.settings => 'Settings',
        MasterAdminSection.help => 'Help',
      };

  String get _sectionSubtitle => switch (_activeSection) {
        MasterAdminSection.dashboard =>
          'Overview of revenue, students, and coordinators',
        MasterAdminSection.courses => 'All courses across the organization',
        MasterAdminSection.coordinators =>
          'Manage coordinators, courses, payouts, and leaves',
        MasterAdminSection.analytics => 'Revenue and expense breakdown',
        MasterAdminSection.settings =>
          'Organization settings and preferences',
        MasterAdminSection.help => 'Support and documentation',
      };

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppTheme.emerald,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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

  Widget _buildContentArea({required bool showDesktopTopBar}) {
    return Container(
      color: AppTheme.cream,
      child: Column(
        children: [
          if (showDesktopTopBar)
            MasterAdminDesktopTopBar(
              title: _sectionTitle,
              subtitle: _sectionSubtitle,
              app: widget.app,
            ),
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

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.sizeOf(context).width < AppBreakpoints.tablet;

    if (isMobile) {
      return Scaffold(
        backgroundColor: AppTheme.cream,
        drawer: MasterAdminSidebar(
          activeSection: _activeSection,
          isCollapsed: _sidebarCollapsed,
          isMobile: true,
          onSelectSection: (section) => setState(() => _activeSection = section),
          onToggleCollapse: (v) => setState(() => _sidebarCollapsed = v),
          onLogout: widget.app.goLanding,
        ),
        appBar: MasterAdminMobileAppBar(
          title: _sectionTitle,
          app: widget.app,
        ),
        body: SafeArea(child: _buildContentArea(showDesktopTopBar: false)),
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
              onSelectSection: (section) => setState(() => _activeSection = section),
              onToggleCollapse: (v) => setState(() => _sidebarCollapsed = v),
              onLogout: widget.app.goLanding,
            ),
            Expanded(child: _buildContentArea(showDesktopTopBar: true)),
          ],
        ),
      ),
    );
  }
}