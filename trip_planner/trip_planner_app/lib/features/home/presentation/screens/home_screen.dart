import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../auth/domain/models/user_profile.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../community/presentation/screens/reels_feed_screen.dart';
import '../../../discovery/presentation/screens/discovery_screen.dart';
import '../../../planner/presentation/screens/trip_planner_form_screen.dart';
import '../../../innovations/presentation/widgets/emergency_sos_dialog.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(currentUserProvider);

    final displayName = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Yatri');

    return AppScaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Create / Share Yatra Story',
          icon: const Icon(Icons.add_circle_outline_rounded, size: 26, color: AppColors.saffronPrimary),
          onPressed: () => _showCreateContentModal(context),
        ),
        title: Text(
          l10n.appTitle,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          IconButton(
            tooltip: 'Pilgrim Emergency SOS',
            icon: const Icon(Icons.emergency_outlined, color: AppColors.errorRed),
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => const EmergencySosDialog(),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: _selectedTabIndex == 2
                ? const Color(0xFF18181B).withAlpha(240)
                : Colors.white.withAlpha(248),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: _selectedTabIndex == 2
                  ? Colors.white.withAlpha(28)
                  : AppColors.stoneBorder.withAlpha(140),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(_selectedTabIndex == 2 ? 90 : 22),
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
                icon: Icons.play_circle_outline_rounded,
                selectedIcon: Icons.play_circle_filled_rounded,
                label: 'Reels',
              ),
              _buildDockItem(
                index: 3,
                icon: Icons.map_outlined,
                selectedIcon: Icons.map_rounded,
                label: l10n.plannerTab,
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
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: _buildCurrentTab(displayName, user, l10n),
          ),
        ],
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
    final isDarkDock = _selectedTabIndex == 2;
    final activeColor = AppColors.saffronPrimary;
    final inactiveColor = isDarkDock ? Colors.white60 : AppColors.subtleGrey;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withAlpha(isDarkDock ? 45 : 26)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: isSelected ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 200),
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
    switch (_selectedTabIndex) {
      case 1:
        return const DiscoveryScreen(showAppBar: false);
      case 2:
        return const ReelsFeedScreen();
      case 3:
        return const TripPlannerFormScreen();
      case 4:
        return _buildProfileTab(user, l10n);
      default:
        return _buildHomeDashboard(displayName, user, l10n);
    }
  }

  Widget _buildHomeDashboard(
    String displayName,
    UserProfile? user,
    AppLocalizations l10n,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
                  // Welcome Card with Google Avatar support
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          AppColors.saffronPrimary,
                          AppColors.marigoldSecondary,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.saffronPrimary.withAlpha(50),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                l10n.welcomeUser(displayName),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.white24,
                              backgroundImage:
                                  user?.avatarUrl != null &&
                                      user!.avatarUrl!.isNotEmpty
                                  ? NetworkImage(user.avatarUrl!)
                                  : null,
                              child:
                                  user?.avatarUrl == null ||
                                      user!.avatarUrl!.isEmpty
                                  ? const Icon(
                                      Icons.person_rounded,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.tagLine,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Pilot Circuit Info Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.saffronPrimary.withAlpha(25),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.place_rounded,
                                  color: AppColors.saffronPrimary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Pilot Circuit: Mount Abu & Ambaji',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkSlate,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Cross-state pilgrimage corridor spanning Rajasthan and Gujarat with certified aarti schedules, elder accessibility ratings, and offline routing.',
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: AppColors.subtleGrey,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            children: [
                              Chip(
                                avatar: const Icon(
                                  Icons.elderly_rounded,
                                  size: 16,
                                ),
                                label: Text(
                                  l10n.elderAccessibility,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              if (user?.hasSeniorsOrChildren ?? false)
                                const Chip(
                                  avatar: Icon(
                                    Icons.check_circle_rounded,
                                    size: 16,
                                    color: AppColors.satvikGreen,
                                  ),
                                  label: Text(
                                    'Elder Guidance Enabled',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => context.push('/planner'),
                                  icon: const Icon(
                                    Icons.auto_awesome,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Plan Sacred Yatra',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.saffronPrimary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => context.push('/yatra-mitra'),
                                  icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Yatra Mitra AI',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.marigoldSecondary,
                                    foregroundColor: Colors.black87,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _selectedTabIndex = 1;
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.explore_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.exploreTab,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.saffronPrimary,
                                    side: const BorderSide(
                                      color: AppColors.saffronPrimary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push('/aarti-live'),
                                  icon: const Icon(
                                    Icons.notifications_active_outlined,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'Live Aarti Clock',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.saffronPrimary,
                                    side: const BorderSide(
                                      color: AppColors.saffronPrimary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _selectedTabIndex = 3;
                                });
                              },
                              icon: const Icon(
                                Icons.map_rounded,
                                size: 18,
                                color: AppColors.saffronPrimary,
                              ),
                              label: const Text(
                                'View Sacred Map & Ghat Routes',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.saffronPrimary,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.saffronPrimary,
                                side: const BorderSide(
                                  color: AppColors.saffronPrimary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Verified Local Services & Commercial Discovery Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.verified_user_rounded,
                                color: AppColors.satvikGreen,
                                size: 26,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Verified Local Services & Taxis',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkSlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Pre-verified mountain taxi drivers, temple dharamshalas, certified guides, and Satvik bhojanalayas across Mount Abu and Ambaji.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.darkSlate,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => context.push('/services'),
                                  icon: const Icon(Icons.storefront_rounded, size: 18),
                                  label: const Text(
                                    'Browse Services',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.saffronPrimary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push('/merchant/onboard'),
                                  icon: const Icon(Icons.add_business_rounded, size: 18),
                                  label: const Text(
                                    'Join Network',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.saffronPrimary,
                                    side: const BorderSide(color: AppColors.saffronPrimary),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => context.push('/bookings'),
                              icon: const Icon(Icons.confirmation_number_outlined, size: 18, color: AppColors.saffronPrimary),
                              label: const Text(
                                'My Bookings & Passes',
                                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.saffronPrimary),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.saffronPrimary,
                                side: const BorderSide(color: AppColors.saffronPrimary),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Community Yatra Stories & Darshan Moments Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.saffronPrimary.withAlpha(25),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.auto_stories_rounded,
                                  color: AppColors.saffronPrimary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Community Yatra Stories & Tips',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.darkSlate,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Real experiences, darshan photos, accessibility insights, and elder care tips contributed by verified yatris across India.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.darkSlate,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _selectedTabIndex = 1; // Direct jump to merged Explore Tab
                                    });
                                  },
                                  icon: const Icon(Icons.explore_rounded, size: 18),
                                  label: const Text(
                                    'Read Stories',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.saffronPrimary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => context.push('/community/compose'),
                                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                                  label: const Text(
                                    'Write Story',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.saffronPrimary,
                                    side: const BorderSide(color: AppColors.saffronPrimary),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
  }

  Widget _buildProfileTab(UserProfile? user, AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // User Profile / Security Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.profileTab,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ProfileInfoRow(
                    label: 'Email',
                    value: user?.email ?? 'Not available',
                  ),
                  const Divider(height: 16),
                  _ProfileInfoRow(
                    label: 'Phone',
                    value: user?.phone ?? 'Not registered',
                  ),
                  const Divider(height: 16),
                  _ProfileInfoRow(
                    label: 'Home City',
                    value: user?.homeCity ?? 'Not set',
                  ),
                  const Divider(height: 16),
                  _ProfileInfoRow(
                    label: 'Dietary Preference',
                    value: user?.dietaryPreference ?? 'general',
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.selectLanguage,
                        style: const TextStyle(fontSize: 14, color: AppColors.subtleGrey),
                      ),
                      const LanguageSelector(isCompact: true),
                    ],
                  ),
                  const Divider(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/bookings'),
                      icon: const Icon(Icons.receipt_long_outlined, size: 18),
                      label: const Text('My Active Bookings & Passes'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.darkSlate,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // Sign Out Button
          AppButton(
            text: l10n.logout,
            variant: ButtonVariant.outlined,
            icon: Icons.logout_rounded,
            onPressed: () {
              ref.read(authControllerProvider.notifier).signOut();
            },
          ),
        ],
      ),
    );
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
                  subtitle: 'Share temple architecture, Instagram-style reels, or sacred snaps',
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

class _ProfileInfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: AppColors.subtleGrey),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.darkSlate,
          ),
        ),
      ],
    );
  }
}
