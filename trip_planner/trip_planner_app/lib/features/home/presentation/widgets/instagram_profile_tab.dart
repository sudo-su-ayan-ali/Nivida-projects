import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/localization/generated/app_localizations.dart';
import '../../../../app/localization/language_selector.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/media_url_helper.dart';
import '../../../auth/domain/models/user_profile.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../community/domain/models/yatra_story_model.dart';
import '../../../community/presentation/controllers/community_controller.dart';
import '../../../community/presentation/widgets/connected_youtube_channel_card.dart';
import '../../../community/presentation/widgets/reel_player_sheet.dart';
import '../../../discovery/domain/models/yatra_vlog_model.dart';
import '../../../discovery/presentation/screens/vlog_player_screen.dart';
import '../../../predictions/presentation/screens/wallet_screen.dart';
import '../../../social/data/services/social_profile_service.dart';
import '../../../social/presentation/screens/account_search_screen.dart';
import '../../../social/presentation/screens/activity_notifications_screen.dart';
import '../../../social/presentation/screens/edit_profile_screen.dart';
import '../../../social/presentation/screens/saved_collections_screen.dart';

/// Instagram-style Profile view with avatar + stats row, bio, action buttons,
/// 3-column media grid tabs, Connected YouTube Channel modal, and Settings sheet.
class InstagramStyleProfileTab extends ConsumerStatefulWidget {
  final UserProfile? user;

  const InstagramStyleProfileTab({super.key, required this.user});

  @override
  ConsumerState<InstagramStyleProfileTab> createState() =>
      _InstagramStyleProfileTabState();
}

class _InstagramStyleProfileTabState
    extends ConsumerState<InstagramStyleProfileTab> {
  int _selectedSubTab = 0; // 0 = All Posts, 1 = Explore Videos
  int _followersCount = 0;
  int _followingCount = 0;

  @override
  void initState() {
    super.initState();
    _loadFollowStats();
  }

  Future<void> _loadFollowStats() async {
    final userId = widget.user?.id;
    if (userId == null || userId.isEmpty) return;
    final stats = await SocialProfileService.getFollowStats(userId);
    if (!mounted) return;
    setState(() {
      _followersCount = stats.followers;
      _followingCount = stats.following;
    });
  }

  void _openConnectYoutubeSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: const SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: ConnectedYoutubeChannelCard(),
          ),
        ),
      ),
    );
  }

  void _openAccountSettingsSheet(AppLocalizations l10n) {
    final user = widget.user;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppColors.stoneBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                l10n.profileTab,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 12),
              _infoTile('Email', user?.email ?? 'Not available'),
              const Divider(height: 14),
              _infoTile('Phone', user?.phone ?? 'Not registered'),
              const Divider(height: 14),
              _infoTile('Home City', user?.homeCity ?? 'Not set'),
              const Divider(height: 14),
              _infoTile(
                  'Dietary Preference', user?.dietaryPreference ?? 'general'),
              const Divider(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.selectLanguage,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.subtleGrey),
                  ),
                  const LanguageSelector(isCompact: true),
                ],
              ),
              const SizedBox(height: 18),
              if (user?.role == 'platform_admin' ||
                  user?.role == 'content_moderator') ...[
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/admin');
                  },
                  icon: const Icon(Icons.admin_panel_settings_rounded),
                  label: const Text('Admin Operations Portal'),
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ref.read(authControllerProvider.notifier).signOut();
                },
                icon: const Icon(Icons.logout_rounded,
                    color: AppColors.errorRed),
                label: Text(
                  l10n.logout,
                  style: const TextStyle(color: AppColors.errorRed),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.errorRed),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13.5, color: AppColors.subtleGrey)),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.darkSlate,
            ),
          ),
        ),
      ],
    );
  }

  void _openStory(YatraStoryModel story, List<YatraStoryModel> allStories) {
    final resolved = MediaUrlHelper.resolveMediaUrls(
      rawVideoUrl: story.videoUrl,
      rawPhotoUrl: story.photoUrl,
      isReel: story.mediaType == 'reel',
    );
    if (MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl)) {
      final vlog = YatraVlogModel(
        id: 'yt-${story.id}',
        title: story.title,
        creatorName: story.authorName,
        creatorAvatarInitial:
            story.authorName.isNotEmpty ? story.authorName[0].toUpperCase() : 'Y',
        destinationName: story.targetDestination,
        category: 'temple',
        duration: 'YouTube',
        viewsLabel: '${story.viewsCount} views',
        publishedAgo: 'Recent',
        thumbnailUrl: resolved.photoUrl ?? '',
        youtubeUrl: resolved.videoUrl!,
        description: story.content,
      );
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VlogPlayerScreen(
            initialVlog: vlog,
            relatedVlogs: YatraVlogModel.curatedVlogs,
          ),
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReelPlayerSheet(
        story: story,
        onLikeToggle: () =>
            ref.read(communityControllerProvider.notifier).toggleLike(story.id),
        onAddComment: (storyId, author, text) => ref
            .read(communityControllerProvider.notifier)
            .addComment(storyId: storyId, authorName: author, text: text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = widget.user;
    final allStories = ref.watch(communityControllerProvider).stories;
    final currentUserId = user?.id;
    final stories = (currentUserId != null && currentUserId.isNotEmpty)
        ? allStories.where((s) => s.userId == currentUserId).toList()
        : const <YatraStoryModel>[];

    final displayName = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Yatri');
    final handle = '@${displayName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';

    final momentsList = stories.where((s) {
      final resolved = MediaUrlHelper.resolveMediaUrls(
        rawVideoUrl: s.videoUrl,
        rawPhotoUrl: s.photoUrl,
        isReel: s.mediaType == 'reel',
      );
      return !MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl);
    }).toList();

    final videosList = stories.where((s) {
      final resolved = MediaUrlHelper.resolveMediaUrls(
        rawVideoUrl: s.videoUrl,
        rawPhotoUrl: s.photoUrl,
        isReel: s.mediaType == 'reel',
      );
      return MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl);
    }).toList();

    final activeGridItems = _selectedSubTab == 0 ? momentsList : videosList;

    return ColoredBox(
      color: AppColors.pureWhite,
      child: CustomScrollView(
        slivers: [
          // Top Username + Actions Bar
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: AppColors.pureWhite,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 16,
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    handle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.darkSlate,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.verified_rounded,
                    size: 16, color: AppColors.satvikGreen),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Activity & Notifications',
                icon: const Icon(Icons.notifications_none_rounded,
                    color: AppColors.darkSlate),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ActivityNotificationsScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Saved Trip Boards',
                icon: const Icon(Icons.bookmark_border_rounded,
                    color: AppColors.darkSlate),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SavedCollectionsScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Discover People',
                icon: const Icon(Icons.person_search_rounded,
                    color: AppColors.darkSlate),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AccountSearchScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Yatra Wallet',
                icon: const Icon(Icons.account_balance_wallet_outlined,
                    color: AppColors.saffronPrimary),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const WalletScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Share Moment',
                icon: const Icon(Icons.add_box_outlined,
                    color: AppColors.darkSlate),
                onPressed: () => context.push('/community/upload-photo'),
              ),
              IconButton(
                tooltip: 'Settings & Account',
                icon: const Icon(Icons.menu_rounded, color: AppColors.darkSlate),
                onPressed: () => _openAccountSettingsSheet(l10n),
              ),
              const SizedBox(width: 4),
            ],
          ),

          // Avatar + Stats + Bio + Action Buttons
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              AppColors.saffronPrimary,
                              AppColors.marigoldSecondary,
                            ],
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 38,
                          backgroundColor: AppColors.pureWhite,
                          child: CircleAvatar(
                            radius: 35,
                            backgroundColor:
                                AppColors.saffronPrimary.withAlpha(28),
                            child: Text(
                              displayName.isNotEmpty
                                  ? displayName[0].toUpperCase()
                                  : 'Y',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.saffronPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatColumn('${stories.length}', 'Posts'),
                            _buildStatColumn('$_followersCount', 'Followers'),
                            _buildStatColumn('$_followingCount', 'Following'),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.homeCity?.isNotEmpty == true
                        ? '📍 ${user!.homeCity} • Bharat Yatra Pilgrim'
                        : '🙏 Exploring sacred shrines & heritage across India',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.subtleGrey,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Instagram-style Action Buttons Row
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const EditProfileScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.templeStoneSurface,
                            foregroundColor: AppColors.darkSlate,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(
                                  color: AppColors.stoneBorder),
                            ),
                          ),
                          child: const Text('Edit Profile'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _openConnectYoutubeSheet,
                          icon: const Icon(Icons.ondemand_video_rounded,
                              size: 16),
                          label: const Text('YouTube'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.templeStoneSurface,
                            foregroundColor: AppColors.darkSlate,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(
                                  color: AppColors.stoneBorder),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => context.push('/bookings'),
                          icon: const Icon(Icons.receipt_long_outlined,
                              size: 16),
                          label: const Text('My Bookings'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.templeStoneSurface,
                            foregroundColor: AppColors.darkSlate,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(
                                  color: AppColors.stoneBorder),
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

          // Grid / Videos Sub-Tabs
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.stoneBorder),
                  bottom: BorderSide(color: AppColors.stoneBorder),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedSubTab = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _selectedSubTab == 0
                                  ? AppColors.darkSlate
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Icon(
                          Icons.grid_on_rounded,
                          color: _selectedSubTab == 0
                              ? AppColors.darkSlate
                              : AppColors.subtleGrey,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedSubTab = 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _selectedSubTab == 1
                                  ? AppColors.darkSlate
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Icon(
                          Icons.video_library_outlined,
                          color: _selectedSubTab == 1
                              ? AppColors.darkSlate
                              : AppColors.subtleGrey,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3-Column Media Grid
          if (activeGridItems.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.photo_library_outlined,
                          size: 48, color: AppColors.subtleGrey),
                      const SizedBox(height: 10),
                      Text(
                        _selectedSubTab == 0
                            ? 'No Moments posted yet'
                            : 'No Explore videos synced yet',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkSlate,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: () =>
                            context.push('/community/upload-photo'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.saffronPrimary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Share First Moment'),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 108),
              sliver: SliverGrid.builder(
                itemCount: activeGridItems.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemBuilder: (context, index) {
                  final story = activeGridItems[index];
                  final resolved = MediaUrlHelper.resolveMediaUrls(
                    rawVideoUrl: story.videoUrl,
                    rawPhotoUrl: story.photoUrl,
                    isReel: story.mediaType == 'reel',
                  );
                  final thumb = resolved.photoUrl;
                  final isVideo =
                      resolved.videoUrl != null && resolved.videoUrl!.isNotEmpty;

                  return GestureDetector(
                    onTap: () => _openStory(story, stories),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (thumb != null && thumb.isNotEmpty)
                          Image.network(
                            thumb,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: AppColors.templeStoneSurface,
                              child: const Icon(
                                Icons.ondemand_video_rounded,
                                color: AppColors.saffronPrimary,
                              ),
                            ),
                          )
                        else
                          Container(
                            color: AppColors.darkSlate,
                            child: const Icon(
                              Icons.play_circle_fill_rounded,
                              color: Colors.white70,
                              size: 32,
                            ),
                          ),
                        if (isVideo)
                          const Positioned(
                            top: 6,
                            right: 6,
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 20,
                              shadows: [
                                Shadow(color: Colors.black54, blurRadius: 4),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String count, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          count,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.darkSlate,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.subtleGrey,
          ),
        ),
      ],
    );
  }
}
