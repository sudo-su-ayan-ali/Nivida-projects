import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/services/platform_sync_service.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../auth/domain/models/user_profile.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../community/presentation/screens/reels_feed_screen.dart';
import '../../../discovery/presentation/screens/discovery_screen.dart';
import '../../../discovery/presentation/widgets/mini_player_bar.dart';
import '../widgets/home_v2_tab.dart';
import '../widgets/instagram_profile_tab.dart';
import '../../../messaging/presentation/screens/messages_inbox_screen.dart';
import '../../../innovations/presentation/widgets/emergency_sos_dialog.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedTabIndex = 0;
  bool _isDockVisible = true;
  late final PageController _pageController = PageController(
    initialPage: _selectedTabIndex,
  );

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(currentUserProvider);

    final displayName = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Yatri');

    return AppScaffold(
      extendBody: true,
      appBar: _selectedTabIndex == 0
          ? AppBar(
              centerTitle: true,
              leading: IconButton(
                tooltip: 'Create / Share Yatra Story',
                icon: const Icon(Icons.add_circle_outline_rounded,
                    size: 26, color: AppColors.saffronPrimary),
                onPressed: () => _showCreateContentModal(context),
              ),
              title: Text(
                l10n.appTitle,
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
              actions: [
                IconButton(
                  tooltip: 'Report / Support',
                  icon: const Icon(Icons.support_agent_outlined,
                      color: AppColors.saffronPrimary),
                  onPressed: () => showSupportReportDialog(context, ref),
                ),
                IconButton(
                  tooltip: 'Pilgrim Emergency SOS',
                  icon: const Icon(Icons.emergency_outlined,
                      color: AppColors.errorRed),
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => const EmergencySosDialog(),
                    );
                  },
                ),
                const SizedBox(width: 8),
              ],
            )
          : null,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayerBar(),
          RepaintBoundary(
        child: AnimatedSlide(
          offset: _isDockVisible ? Offset.zero : const Offset(0, 1.5),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _isDockVisible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: IgnorePointer(
            ignoring: !_isDockVisible,
            child: SafeArea(
              top: false,
              child: Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.pureWhite.withAlpha(248),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: AppColors.stoneBorder.withAlpha(180),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.darkSlate.withAlpha(22),
                blurRadius: 20,
                spreadRadius: 1,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildDockItem(
                index: 0,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                label: l10n.homeTab,
              ),
              _buildDockItem(
                index: 1,
                icon: Icons.explore_outlined,
                selectedIcon: Icons.explore_rounded,
                label: l10n.exploreTab,
              ),
              _buildDockItem(
                index: 2,
                icon: Icons.auto_awesome_mosaic_outlined,
                selectedIcon: Icons.auto_awesome_mosaic_rounded,
                label: 'Moments',
              ),
              _buildDockItem(
                index: 3,
                icon: Icons.chat_bubble_outline_rounded,
                selectedIcon: Icons.chat_bubble_rounded,
                label: 'Messages',
              ),
              _buildDockItem(
                index: 4,
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                label: l10n.profileTab,
              ),
            ],
          ),
        ),
      ),
          ),
        ),
      ),
      ),
        ],
      ),
      body: NotificationListener<UserScrollNotification>(
        onNotification: (notification) {
          if (notification.direction == ScrollDirection.reverse &&
              _isDockVisible) {
            setState(() => _isDockVisible = false);
          } else if (notification.direction == ScrollDirection.forward &&
              !_isDockVisible) {
            setState(() => _isDockVisible = true);
          }
          return false;
        },
        child: Column(
          children: [
            const OfflineBanner(),
            if (_selectedTabIndex == 0) const OfficialNoticesBanner(),
            Expanded(
              child: _buildCurrentTab(displayName, user, l10n),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDockItem({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
  }) {
    final isSelected = _selectedTabIndex == index;
    final activeColor = AppColors.saffronPrimary;
    final inactiveColor = AppColors.subtleGrey;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (_selectedTabIndex != index) {
            setState(() {
              _selectedTabIndex = index;
              _isDockVisible = true;
            });
            _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
            );
          }
        },
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withAlpha(26)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: Icon(
                  isSelected ? selectedIcon : icon,
                  size: 22,
                  color: isSelected ? activeColor : inactiveColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.1,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTab(
    String displayName,
    UserProfile? user,
    AppLocalizations l10n,
  ) {
    final tabs = [
      HomeV2Tab(displayName: displayName, user: user),
      const DiscoveryScreen(showAppBar: false),
      ReelsFeedScreen(isTabActive: _selectedTabIndex == 2),
      const MessagesInboxScreen(),
      _buildProfileTab(user, l10n),
    ];

    return PageView(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      children: List.generate(tabs.length, (index) {
        return _KeepAliveTab(
          child: TickerMode(
            enabled: _selectedTabIndex == index,
            child: RepaintBoundary(child: tabs[index]),
          ),
        );
      }),
    );
  }

  Widget _buildProfileTab(UserProfile? user, AppLocalizations l10n) {
    return InstagramStyleProfileTab(user: user);
  }

  void _showCreateContentModal(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.saffronPrimary.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.add_photo_alternate_rounded,
                        color: AppColors.saffronPrimary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Create & Share Content',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkSlate,
                          ),
                        ),
                        Text(
                          'Inspire fellow yatris with your journey',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.subtleGrey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildCreationOption(
                  ctx,
                  icon: Icons.videocam_rounded,
                  title: 'Record Live Video / Snap Darshan Photo',
                  subtitle: 'Open sacred camera to shoot reels, click photos, or pick from gallery',
                  color: Colors.redAccent,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/community/upload-photo');
                  },
                ),
                const SizedBox(height: 12),
                _buildCreationOption(
                  ctx,
                  icon: Icons.edit_note_rounded,
                  title: 'Share Yatra Story / Review',
                  subtitle: 'Write darshan tips, elder guidance, or temple experience',
                  color: AppColors.saffronPrimary,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/community/compose');
                  },
                ),
                const SizedBox(height: 12),
                _buildCreationOption(
                  ctx,
                  icon: Icons.photo_library_rounded,
                  title: 'Upload Sacred Darshan Photo or Reel',
                  subtitle: 'Share temple architecture, Yatra Reels, or sacred snaps',
                  color: AppColors.peacockTeal,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/community/upload-photo');
                  },
                ),
                const SizedBox(height: 12),
                _buildCreationOption(
                  ctx,
                  icon: Icons.video_library_rounded,
                  title: 'Explore Community Yatra Stories & Reels',
                  subtitle: 'Browse reels, snaps, and reviews directly in the Explore Tab',
                  color: AppColors.saffronPrimary,
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _selectedTabIndex = 1; // Direct jump to merged Explore Tab
                    });
                  },
                ),
                const SizedBox(height: 12),
                _buildCreationOption(
                  ctx,
                  icon: Icons.add_road_rounded,
                  title: 'Create Custom Pilgrimage Plan',
                  subtitle: 'Craft and share your own personalized pilgrimage itinerary',
                  color: AppColors.marigoldSecondary,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/planner');
                  },
                ),
                const SizedBox(height: 12),
                _buildCreationOption(
                  ctx,
                  icon: Icons.storefront_rounded,
                  title: 'Register Local Pilgrim Service',
                  subtitle: 'List your dharamshala, taxi, bhojanalaya, or guide service',
                  color: AppColors.satvikGreen,
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/merchant/onboard');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCreationOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.stoneBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.subtleGrey,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.subtleGrey,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _KeepAliveTab extends StatefulWidget {
  final Widget child;
  const _KeepAliveTab({required this.child});

  @override
  State<_KeepAliveTab> createState() => _KeepAliveTabState();
}

class _KeepAliveTabState extends State<_KeepAliveTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
