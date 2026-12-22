import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import  'package:shikshahub/state/navigation_state.dart';
import '../../theme/app_theme.dart';
import '../super_admin/widget/admin_sidebar.dart';
import '../super_admin/widget/admin_top_bar.dart';
import '../super_admin/widget/analytics_section.dart';
import '../super_admin/widget/approval_section.dart';
import '../super_admin/widget/dashboard_section.dart';
import '../super_admin/widget/master_admin_section.dart';
import '../super_admin/widget/settings_section.dart';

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

  void _showMessage(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
          onViewAllMasterAdmins: () {
            setState(() => _activeSection = 'Master Admins');
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: SafeArea(
        child: Row(
          children: [
            AdminSidebar(
              activeSection: _activeSection,
              expanded: _sidebarExpanded,
              onSelectSection: (section) {
                setState(() => _activeSection = section);
              },
              onLogout: widget.app.goLanding,
              onToggleExpand: () {
                setState(() => _sidebarExpanded = !_sidebarExpanded);
              },
            ),
            Expanded(
              child: Column(
                children: [
                  AdminTopBar(title: _activeSection),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final horizontalPadding =
                            constraints.maxWidth > 1200 ? 28.0 : 20.0;

                        return SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            22,
                            horizontalPadding,
                            32,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1180),
                              child: _buildCurrentSection(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}