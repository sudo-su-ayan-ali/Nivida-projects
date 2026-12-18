import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/media_url_helper.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../community/domain/models/yatra_story_model.dart';
import '../../../community/presentation/controllers/community_controller.dart';
import '../../../community/presentation/widgets/reel_player_sheet.dart';
import '../../../discovery/domain/models/yatra_vlog_model.dart';
import '../../../discovery/presentation/screens/vlog_player_screen.dart';
import '../../../messaging/presentation/controllers/messaging_controller.dart';
import '../../../messaging/presentation/screens/chat_detail_screen.dart';
import '../../data/services/social_profile_service.dart';

/// Public Instagram-style profile screen for any creator or yatri.
class PublicProfileScreen extends ConsumerStatefulWidget {
  final String? userId;
  final String fallbackName;
  final PublicCreatorProfile? initialProfile;

  const PublicProfileScreen({
    super.key,
    this.userId,
    required this.fallbackName,
    this.initialProfile,
  });

  @override
  ConsumerState<PublicProfileScreen> createState() =>
      _PublicProfileScreenState();
}

class _PublicProfileScreenState extends ConsumerState<PublicProfileScreen> {
  PublicCreatorProfile? _profile;
  List<YatraStoryModel> _remotePosts = [];
  bool _isLoading = true;
  bool _isFollowBusy = false;
  int _selectedSubTab = 0;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await SocialProfileService.fetchPublicProfile(
      userId: widget.userId ?? widget.initialProfile?.id,
      authorName: widget.fallbackName,
    );
    final resolvedUserId = profile?.id ?? widget.userId;
    final posts = await SocialProfileService.fetchCreatorStories(
      userId: resolvedUserId,
      authorName: widget.fallbackName,
    );
    if (!mounted) return;
    setState(() {
      _profile = profile ?? _profile;
      _remotePosts = posts;
      _isLoading = false;
    });
  }

  Future<void> _handleToggleFollow() async {
    final profile = _profile;
    if (profile == null || _isFollowBusy) return;
    setState(() => _isFollowBusy = true);
    final nextFollowing = await SocialProfileService.toggleFollow(
      targetUserId: profile.id,
      currentlyFollowing: profile.isFollowing,
    );
    if (!mounted) return;
    setState(() {
      _isFollowBusy = false;
      if (nextFollowing != profile.isFollowing) {
        _profile = profile.copyWith(
          isFollowing: nextFollowing,
          followersCount: nextFollowing
              ? profile.followersCount + 1
              : (profile.followersCount - 1).clamp(0, 999999),
        );
      }
    });
  }

  void _openDirectMessage() {
    final name = _profile?.fullName ?? widget.fallbackName;
    final threadId = ref.read(messagingControllerProvider.notifier).createThread(
          name,
          recipientUserId: _profile?.id ?? widget.userId,
          handle: _profile?.handle,
        );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatDetailScreen(threadId: threadId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider);
    final communityState = ref.watch(communityControllerProvider);

    final fallbackHandle =
        '@${widget.fallbackName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final displayHandle = _profile?.handle ?? fallbackHandle;
    final displayName = _profile?.fullName ?? widget.fallbackName;
    final isOwnProfile =
        currentUser != null && _profile != null && currentUser.id == _profile!.id;

    // Merge remote creator posts with in-memory community posts by this creator
    final seenIds = <String>{};
    final allPosts = <YatraStoryModel>[
      ..._remotePosts,
      ...communityState.stories.where((s) {
        if (widget.userId != null && s.userId == widget.userId) return true;
        return s.authorName.toLowerCase() == displayName.toLowerCase();
      }),
    ].where((s) => seenIds.add(s.id)).toList();

    final videoPosts = allPosts.where((s) {
      final resolved = MediaUrlHelper.resolveMediaUrls(
        rawVideoUrl: s.videoUrl,
        rawPhotoUrl: s.photoUrl,
        isReel: s.mediaType == 'reel',
      );
      return MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl);
    }).toList();

    final gridItems = _selectedSubTab == 0 ? allPosts : videoPosts;

    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                displayHandle,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.darkSlate,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.verified_rounded,
              size: 16,
              color: AppColors.saffronPrimary,
            ),
          ],
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                          backgroundImage: _profile?.avatarUrl != null &&
                                  _profile!.avatarUrl!.isNotEmpty
                              ? NetworkImage(_profile!.avatarUrl!)
                              : null,
                          child: _profile?.avatarUrl == null ||
                                  _profile!.avatarUrl!.isEmpty
                              ? Text(
                                  displayName[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.saffronPrimary,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _StatCol(value: '${allPosts.length}', label: 'Posts'),
                            _StatCol(
                              value: '${_profile?.followersCount ?? 0}',
                              label: 'Followers',
                            ),
                            _StatCol(
                              value: '${_profile?.followingCount ?? 0}',
                              label: 'Following',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkSlate,
                    ),
                  ),
                  if (_profile?.homeCity?.isNotEmpty == true)
                    Text(
                      '📍 ${_profile!.homeCity}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.subtleGrey,
                      ),
                    ),
                  if (_profile?.bio?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      _profile!.bio!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.darkSlate,
                      ),
                    ),
                  ],
                  if (!isOwnProfile) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (_profile != null)
                          Expanded(
                            child: ElevatedButton(
                              onPressed:
                                  _isFollowBusy ? null : _handleToggleFollow,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _profile!.isFollowing
                                    ? AppColors.pureWhite
                                    : AppColors.saffronPrimary,
                                foregroundColor: _profile!.isFollowing
                                    ? AppColors.darkSlate
                                    : Colors.white,
                                side: _profile!.isFollowing
                                    ? const BorderSide(
                                        color: AppColors.stoneBorder)
                                    : null,
                              ),
                              child: Text(
                                _profile!.isFollowing ? 'Following' : 'Follow',
                              ),
                            ),
                          ),
                        if (_profile != null) const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openDirectMessage,
                            icon: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 16,
                            ),
                            label: const Text('Message'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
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
                        padding: const EdgeInsets.symmetric(vertical: 11),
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
                          size: 21,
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
                        padding: const EdgeInsets.symmetric(vertical: 11),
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
                          Icons.play_circle_outline_rounded,
                          size: 22,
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
          if (_isLoading && gridItems.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (gridItems.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'No public posts yet.',
                  style: TextStyle(color: AppColors.subtleGrey),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(2),
              sliver: SliverGrid.builder(
                itemCount: gridItems.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
                ),
                itemBuilder: (context, index) {
                  final story = gridItems[index];
                  final resolved = MediaUrlHelper.resolveMediaUrls(
                    rawVideoUrl: story.videoUrl,
                    rawPhotoUrl: story.photoUrl,
                    isReel: story.mediaType == 'reel',
                  );
                  final thumb = resolved.photoUrl;
                  final isVideo =
                      resolved.videoUrl != null && resolved.videoUrl!.isNotEmpty;

                  return GestureDetector(
                    onTap: () {
                      if (MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl)) {
                        final vlog = YatraVlogModel(
                          id: 'yt-${story.id}',
                          title: story.title,
                          creatorName: story.authorName,
                          creatorAvatarInitial: story.authorName.isNotEmpty
                              ? story.authorName[0].toUpperCase()
                              : 'Y',
                          destinationName: story.targetDestination,
                          category: story.category,
                          duration: 'YouTube',
                          viewsLabel: '${story.viewsCount} views',
                          publishedAgo: 'Creator Upload',
                          youtubeUrl: resolved.videoUrl!,
                          thumbnailUrl: thumb ?? '',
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
                      } else {
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => ReelPlayerSheet(
                            story: story,
                            onLikeToggle: () => ref
                                .read(communityControllerProvider.notifier)
                                .toggleLike(story.id),
                            onAddComment: (storyId, author, text) => ref
                                .read(communityControllerProvider.notifier)
                                .addComment(
                                  storyId: storyId,
                                  authorName: author,
                                  text: text,
                                ),
                          ),
                        );
                      }
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(
                          color: AppColors.stoneBorder.withAlpha(80),
                          child: thumb != null && thumb.isNotEmpty
                              ? Image.network(
                                  thumb,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.temple_hindu_rounded,
                                    color: AppColors.subtleGrey,
                                  ),
                                )
                              : const Icon(
                                  Icons.temple_hindu_rounded,
                                  color: AppColors.subtleGrey,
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
}

class _StatCol extends StatelessWidget {
  final String value;
  final String label;

  const _StatCol({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppColors.darkSlate,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.subtleGrey,
          ),
        ),
      ],
    );
  }
}
