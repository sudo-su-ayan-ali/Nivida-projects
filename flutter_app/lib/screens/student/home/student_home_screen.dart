
import 'package:flutter/material.dart';
import 'package:shikshahub/theme/app_theme.dart';

import 'package:shikshahub/screens/student/widget/student_bottom_navigation.dart';
import 'package:shikshahub/screens/student/widget/student_sidebar.dart';
import 'package:shikshahub/screens/student/widget/student_top_bar.dart';
import 'package:shikshahub/screens/student/sections/continue_learning_section.dart';
import 'package:shikshahub/screens/student/sections/quick_access_section.dart';
import 'package:shikshahub/screens/student/sections/recommended_course_section.dart';
import 'package:shikshahub/screens/student/sections/upcoming_section.dart';
import 'package:shikshahub/screens/student/sections/welcome_section.dart';


class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() =>
      _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {

  // ------------------------------------------------------------
  // STATE
  // ------------------------------------------------------------

  int _selectedIndex = 0;

  bool _isSidebarExpanded = true;

  // Responsive breakpoint
  static const double _mobileBreakpoint = 800;

  // ------------------------------------------------------------
  // NAVIGATION
  // ------------------------------------------------------------

  void _onDestinationSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _toggleSidebar() {
    setState(() {
      _isSidebarExpanded = !_isSidebarExpanded;
    });
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {

        final bool isMobile =
            constraints.maxWidth < _mobileBreakpoint;

        return Scaffold(
          backgroundColor: AppTheme.cream,

          // Main layout
          body: Row(
            children: [

              // Desktop sidebar
              if (!isMobile)
                StudentSidebar(
                  selectedIndex: _selectedIndex,
                  isExpanded: _isSidebarExpanded,
                  onDestinationSelected:
                      _onDestinationSelected,
                  onToggle: _toggleSidebar,
                ),

              // Main screen content
              Expanded(
                child: _buildMainContent(),
              ),
            ],
          ),

          // Mobile bottom navigation
          bottomNavigationBar: isMobile
              ? StudentBottomNavigation(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected:
                      _onDestinationSelected,
                )
              : null,
        );
      },
    );
  }

  // ------------------------------------------------------------
  // MAIN CONTENT
  // ------------------------------------------------------------

  Widget _buildMainContent() {
    return SafeArea(
      child: CustomScrollView(
        slivers: [

          // Top bar
          SliverToBoxAdapter(
            child: const StudentTopBar(
              title: 'Home',
            ),
          ),

          // Home screen sections
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 24,
            ),

            sliver: SliverList(
              delegate: SliverChildListDelegate(
                [

                  // Welcome banner
                  const WelcomeSection(),

                  const SizedBox(height: 28),

                  // Continue learning
                  const ContinueLearningSection(),

                  const SizedBox(height: 28),

                  // Quick access
                  const QuickAccessSection(),

                  const SizedBox(height: 28),

                  // Recommended courses
                  const RecommendedCoursesSection(),

                  const SizedBox(height: 28),

                  // Upcoming activities
                  const UpcomingSection(),

                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
