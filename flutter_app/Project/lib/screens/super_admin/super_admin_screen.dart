import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/state/navigation_state.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/widgets/responsive.dart';
import 'widget/admin_sidebar.dart';
import 'widget/admin_top_bar.dart';
import 'widget/analytics_section.dart';
import 'widget/approval_section.dart';
import 'widget/dashboard_section.dart';
import 'widget/master_admin_section.dart';
import 'widget/settings_section.dart';

/// Redesigned multi-tab Super Admin Dashboard with responsive desktop sidebar
/// and mobile NavigationBar/Drawer shell preserving tenant onboarding,
/// live approvals, revenue analytics, and platform security settings.
class SuperAdminScreen extends StatefulWidget {
  final NavigationStore app;

  const SuperAdminScreen({
    super.key,
    required this.app,
  });

  @override
  State<SuperAdminScreen> createState() => _SuperAdminScreenState();
}

class _SuperAdminScreenState extends State<SuperAdminScreen> {
  String _activeSection = 'Dashboard';
  bool _sidebarExpanded = true;
  String _approvalFilter = 'all';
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

  static const List<({
    String key,
    String mobileLabel,
    IconData icon,
    IconData activeIcon,
  })> _navTabs = [
    (
      key: 'Dashboard',
      mobileLabel: 'Home',
      icon: Icons.space_dashboard_outlined,
      activeIcon: Icons.space_dashboard_rounded,
    ),
    (
      key: 'Master Admins',
      mobileLabel: 'Orgs',
      icon: Icons.admin_panel_settings_outlined,
      activeIcon: Icons.admin_panel_settings_rounded,
    ),
    (
      key: 'Analytics',
      mobileLabel: 'Stats',
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics_rounded,
    ),
    (
      key: 'Approvals',
      mobileLabel: 'Queue',
      icon: Icons.fact_check_outlined,
      activeIcon: Icons.fact_check_rounded,
    ),
    (
      key: 'Settings',
      mobileLabel: 'Settings',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
    ),
  ];

  String get _eyebrow => switch (_activeSection) {
        'Master Admins' => 'TENANT DIRECTORY',
        'Analytics' => 'PLATFORM ANALYTICS',
        'Approvals' => 'REGISTRATION QUEUE',
        'Settings' => 'PLATFORM SETTINGS',
        _ => 'PLATFORM GOVERNANCE',
      };

  String get _subtitle => switch (_activeSection) {
        'Master Admins' =>
          'Registered organizations, seats, owners, and platform revenue',
        'Analytics' =>
          'Monthly revenue trend and organization performance breakdown',
        'Approvals' =>
          'Review, inspect, approve, or reject institution registration requests',
        'Settings' =>
          'Profile, security, notification rules, and platform configuration',
        _ =>
          'Monitor organizations, revenue momentum, and pending onboarding requests',
      };

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _selectSection(String section) {
    setState(() => _activeSection = section);
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
  }

  Widget _buildCurrentSection() {
    switch (_activeSection) {
      case 'Master Admins':
        return const MasterAdminsSection();
      case 'Analytics':
        return const AnalyticsSection(monthlyRevenue: _monthlyRevenue);
      case 'Approvals':
        return ApprovalsSection(
          activeFilter: _approvalFilter,
          onFilterChanged: (value) => setState(() => _approvalFilter = value),
          onShowMessage: _showMessage,
        );
      case 'Settings':
        return SettingsSection(onShowMessage: _showMessage);
      case 'Dashboard':
      default:
        return DashboardSection(
          monthlyRevenue: _monthlyRevenue,
          onViewAllMasterAdmins: () => _selectSection('Master Admins'),
          onOpenApprovals: () => _selectSection('Approvals'),
        );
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
            child: _buildCurrentSection(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount =
        tenants.where((t) => t.status == TenantStatus.pending).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < AppBreakpoints.tablet;

        if (isMobile) {
          final currentIndex =
              _navTabs.indexWhere((tab) => tab.key == _activeSection);
          return Scaffold(
            backgroundColor: AppTheme.cream,
            drawer: AdminSidebar(
              activeSection: _activeSection,
              expanded: true,
              isMobile: true,
              onSelectSection: _selectSection,
              onLogout: widget.app.goLanding,
              onToggleExpand: () {},
            ),
            appBar: SuperAdminMobileAppBar(title: _activeSection),
            body: SafeArea(child: _buildScrollBody(horizontalPadding: 16)),
            bottomNavigationBar: NavigationBar(
              backgroundColor: Colors.white,
              elevation: 0,
              selectedIndex: currentIndex >= 0 ? currentIndex : 0,
              indicatorColor: AppTheme.lavender,
              onDestinationSelected: (idx) => _selectSection(_navTabs[idx].key),
              destinations: [
                for (final tab in _navTabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    selectedIcon: Icon(tab.activeIcon),
                    label: tab.mobileLabel,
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
                AdminSidebar(
                  activeSection: _activeSection,
                  expanded: _sidebarExpanded,
                  onSelectSection: _selectSection,
                  onLogout: widget.app.goLanding,
                  onToggleExpand: () =>
                      setState(() => _sidebarExpanded = !_sidebarExpanded),
                ),
                Expanded(
                  child: Column(
                    children: [
                      AdminTopBar(
                        eyebrow: _eyebrow,
                        subtitle: _subtitle,
                        pendingApprovals: pendingCount,
                        onHome: widget.app.goLanding,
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
