import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/media_url_helper.dart';
import '../../../discovery/domain/models/yatra_vlog_model.dart';
import '../../../discovery/presentation/screens/vlog_player_screen.dart';
import '../../../messaging/presentation/widgets/share_to_dm_sheet.dart';
import '../../../predictions/presentation/controllers/prediction_wallet_controller.dart';
import '../../../predictions/presentation/widgets/create_prediction_sheet.dart';
import '../../../predictions/presentation/widgets/moment_prediction_card.dart';
import '../../../social/presentation/screens/public_profile_screen.dart';
import '../../../social/presentation/screens/saved_collections_screen.dart';
import '../../../social/presentation/widgets/yatra_stories_bar.dart';
import '../../domain/models/yatra_story_model.dart';
import '../controllers/community_controller.dart';
import '../widgets/in_app_reel_player.dart';

/// Scrollable social feed of Yatra Moments (reels, snaps, and posts)
/// where each card automatically resizes to its media aspect ratio.
class ReelsFeedScreen extends ConsumerStatefulWidget {
  final bool isTabActive;

  const ReelsFeedScreen({super.key, this.isTabActive = true});

  @override
  ConsumerState<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends ConsumerState<ReelsFeedScreen> {
  String? _activeStoryId;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(communityControllerProvider);
    final controller = ref.read(communityControllerProvider.notifier);

    // Merge all YouTube Long videos, YouTube Shorts, Reels, Snaps, and Photos
    // into a unified Instagram-style user feed.
    final feedItems = state.stories;

    if (state.isLoading && feedItems.isEmpty) {
      return const ColoredBox(
        color: AppColors.templeStoneSurface,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.saffronPrimary),
        ),
      );
    }

    if (feedItems.isEmpty) {
      return ColoredBox(
        color: AppColors.templeStoneSurface,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.auto_awesome_motion_outlined,
                    size: 56, color: AppColors.subtleGrey),
                const SizedBox(height: 12),
                const Text(
                  'No Yatra Moments yet',
                  style: TextStyle(
                    color: AppColors.darkSlate,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Be the first yatri to share a devotional moment, reel, or snap!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.subtleGrey, fontSize: 13),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => context.push('/community/upload-photo'),
                  icon: const Icon(Icons.add_a_photo_rounded),
                  label: const Text('Share Yatra Moment'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.saffronPrimary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final effectiveActiveId = _activeStoryId ?? feedItems.first.id;
    final predictions = ref.watch(predictionWalletProvider).predictions;

    return ColoredBox(
      color: AppColors.templeStoneSurface,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: AppColors.templeStoneSurface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 16,
            title: const Row(
              children: [
                Icon(Icons.auto_awesome_rounded,
                    color: AppColors.saffronPrimary, size: 20),
                SizedBox(width: 8),
                Text(
                  'Yatra Moments',
                  style: TextStyle(
                    color: AppColors.darkSlate,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: OutlinedButton.icon(
                  onPressed: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: AppColors.pureWhite,
                      shape: const RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                      builder: (_) => const CreatePredictionSheet(),
                    );
                  },
                  icon: const Icon(Icons.poll_outlined, size: 16),
                  label: const Text('Predict'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.saffronPrimary,
                    side: const BorderSide(color: AppColors.saffronPrimary),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    minimumSize: const Size(0, 34),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: FilledButton.icon(
                  onPressed: () => context.push('/community/upload-photo'),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Post'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.saffronPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    minimumSize: const Size(0, 34),
                  ),
                ),
              ),
            ],
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: YatraStoriesBar(),
            ),
          ),
          if (predictions.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              sliver: SliverList.separated(
                itemCount: predictions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) =>
                    MomentPredictionCard(prediction: predictions[index]),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 108),
            sliver: SliverList.separated(
              itemCount: feedItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final story = feedItems[index];
                final isLiked = state.likedStoryIds.contains(story.id);
                return _ReelPageItem(
                  story: story,
                  isLiked: isLiked,
                  isActive: widget.isTabActive && story.id == effectiveActiveId,
                  onActivate: () {
                    if (_activeStoryId != story.id) {
                      setState(() => _activeStoryId = story.id);
                    }
                  },
                  onLikeToggle: () => controller.toggleLike(story.id),
                  onAddComment: (authorName, text) => controller.addComment(
                    storyId: story.id,
                    authorName: authorName,
                    text: text,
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

class _ReelPageItem extends StatefulWidget {
  final YatraStoryModel story;
  final bool isLiked;
  final bool isActive;
  final VoidCallback onActivate;
  final VoidCallback onLikeToggle;
  final void Function(String authorName, String text) onAddComment;

  const _ReelPageItem({
    required this.story,
    required this.isLiked,
    required this.isActive,
    required this.onActivate,
    required this.onLikeToggle,
    required this.onAddComment,
  });

  @override
  State<_ReelPageItem> createState() => _ReelPageItemState();
}

class _ReelPageItemState extends State<_ReelPageItem> {
  bool _showHeart = false;
  bool _isDescriptionExpanded = false;

  void _handleDoubleTap() {
    if (!widget.isLiked) {
      widget.onLikeToggle();
    }
    setState(() => _showHeart = true);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showHeart = false);
    });
  }

  void _openCommentsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final commentCtrl = TextEditingController();
        final comments = List<YatraComment>.from(widget.story.comments);
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
              ),
              child: Container(
                height: MediaQuery.of(sheetCtx).size.height * 0.62,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 8, bottom: 4),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Darshan Comments (${comments.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.darkSlate,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 20),
                            onPressed: () => Navigator.pop(sheetCtx),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: comments.isEmpty
                          ? const Center(
                              child: Text(
                                'No comments yet. Be the first to share blessings!',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: comments.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 16),
                              itemBuilder: (_, idx) {
                                final c = comments[idx];
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor:
                                          AppColors.saffronPrimary.withAlpha(30),
                                      child: Text(
                                        c.authorName.isNotEmpty
                                            ? c.authorName[0].toUpperCase()
                                            : 'Y',
                                        style: const TextStyle(
                                          color: AppColors.saffronPrimary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            c.authorName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            c.text,
                                            style:
                                                const TextStyle(fontSize: 13),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: commentCtrl,
                              decoration: InputDecoration(
                                hintText: 'Write a spiritual comment...',
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                filled: true,
                                fillColor: Colors.grey.shade100,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.send_rounded,
                                color: AppColors.saffronPrimary),
                            onPressed: () {
                              final text = commentCtrl.text.trim();
                              if (text.isEmpty) return;
                              final newComment = YatraComment(
                                id: 'cmt-${DateTime.now().millisecondsSinceEpoch}',
                                authorName: 'Devotee Yatri',
                                text: text,
                                createdAt: DateTime.now(),
                              );
                              setSheetState(() => comments.add(newComment));
                              widget.onAddComment('Devotee Yatri', text);
                              commentCtrl.clear();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _handleShare() {
    final story = widget.story;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.send_rounded,
                  color: AppColors.saffronPrimary),
              title: const Text('Send in Direct Message'),
              onTap: () {
                Navigator.pop(ctx);
                ShareToDmSheet.show(
                  context,
                  title: story.title,
                  storyId: story.id,
                  mediaUrl: story.videoUrl ?? story.photoUrl,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded,
                  color: AppColors.peacockTeal),
              title: const Text('Copy Link'),
              onTap: () {
                Navigator.pop(ctx);
                final link = story.videoUrl ?? story.photoUrl ?? '';
                final shareText =
                    '🙏 Watch this sacred ${story.mediaType.toUpperCase()} on Bharat Yatra:\n'
                    '"${story.title}"\n'
                    'Destination: ${story.targetDestination}\n'
                    'By: ${story.authorName}'
                    '${link.isNotEmpty ? "\n$link" : ""}';
                Clipboard.setData(ClipboardData(text: shareText));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Copied reel link for ${story.targetDestination}!'),
                    backgroundColor: AppColors.saffronPrimary,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final isReel = story.mediaType == 'reel';
    final resolved = MediaUrlHelper.resolveMediaUrls(
      rawVideoUrl: story.videoUrl,
      rawPhotoUrl: story.photoUrl,
      isReel: isReel,
    );

    return GestureDetector(
      onTap: widget.onActivate,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.pureWhite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.stoneBorder),
          boxShadow: [
            BoxShadow(
              color: AppColors.darkSlate.withAlpha(18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
              // Post Header: Profile Picture + Username + Destination
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PublicProfileScreen(
                                userId: story.userId,
                                fallbackName: story.authorName,
                              ),
                            ),
                          );
                        },
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: AppColors.saffronPrimary,
                              child: Text(
                                story.authorName.isNotEmpty
                                    ? story.authorName[0].toUpperCase()
                                    : 'Y',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                story.authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.darkSlate,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (story.isVerified) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified_rounded,
                                  size: 15, color: AppColors.satvikGreen),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isReel
                            ? AppColors.saffronPrimary.withAlpha(24)
                            : AppColors.peacockTeal.withAlpha(24),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        story.targetDestination,
                        style: TextStyle(
                          color: isReel
                              ? AppColors.saffronPrimary
                              : AppColors.peacockTeal,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.stoneBorder),

              // Middle Media Area (16:9 for YouTube Long vlogs, 4:5 for Reels/Photos)
              AspectRatio(
                aspectRatio:
                    MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl)
                        ? 16 / 9
                        : 4 / 5,
                child: ColoredBox(
                  color: Colors.black,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      InAppReelPlayer(
                        videoUrl: resolved.videoUrl,
                        photoUrl: resolved.photoUrl,
                        isActive: widget.isActive,
                        onDoubleTap: _handleDoubleTap,
                      ),
                      if (MediaUrlHelper.isLongYouTubeVideo(resolved.videoUrl))
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.black87,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: const Size(0, 32),
                            ),
                            icon: const Icon(Icons.ondemand_video_rounded,
                                size: 16),
                            label: const Text('Full Vlog',
                                style: TextStyle(fontSize: 11.5)),
                            onPressed: () {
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
                            },
                          ),
                        ),
                      if (_showHeart)
                        const IgnorePointer(
                          child: Center(
                            child: Icon(
                              Icons.favorite_rounded,
                              color: Colors.redAccent,
                              size: 88,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Bottom-left Action Row (Like, Comment, Share) + Media Badge
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 14, 4),
                child: Row(
                  children: [
                    _buildCardAction(
                      icon: widget.isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: widget.isLiked
                          ? AppColors.errorRed
                          : AppColors.darkSlate,
                      label: '${story.likesCount}',
                      onTap: widget.onLikeToggle,
                    ),
                    const SizedBox(width: 16),
                    _buildCardAction(
                      icon: Icons.chat_bubble_outline_rounded,
                      color: AppColors.darkSlate,
                      label: '${story.comments.length}',
                      onTap: _openCommentsSheet,
                    ),
                    const SizedBox(width: 16),
                    _buildCardAction(
                      icon: Icons.share_rounded,
                      color: AppColors.peacockTeal,
                      label: 'Share',
                      onTap: _handleShare,
                    ),
                    const SizedBox(width: 14),
                    _buildCardAction(
                      icon: Icons.bookmark_border_rounded,
                      color: AppColors.darkSlate,
                      label: 'Save',
                      onTap: () {
                        SaveToBoardSheet.show(
                          context,
                          itemType: story.mediaType,
                          itemRefId: story.id,
                          title: story.title,
                          subtitle: story.targetDestination,
                          thumbnailUrl: story.photoUrl,
                          mediaUrl: story.videoUrl ?? story.photoUrl,
                        );
                      },
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.templeStoneSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.stoneBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isReel
                                ? Icons.play_circle_outline_rounded
                                : Icons.photo_camera_outlined,
                            size: 13,
                            color: AppColors.saffronPrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isReel ? 'Reel' : 'Snap',
                            style: const TextStyle(
                              color: AppColors.darkSlate,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Caption & Audio Title
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      story.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.darkSlate,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                      alignment: Alignment.topLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            story.content,
                            maxLines: _isDescriptionExpanded ? null : 2,
                            overflow: _isDescriptionExpanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.subtleGrey,
                              fontSize: 12.5,
                              height: 1.35,
                            ),
                          ),
                          if (story.content.length > 75 ||
                              story.content.contains('\n'))
                            GestureDetector(
                              onTap: () => setState(() =>
                                  _isDescriptionExpanded =
                                      !_isDescriptionExpanded),
                              child: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  _isDescriptionExpanded
                                      ? 'Show less'
                                      : 'Read more',
                                  style: const TextStyle(
                                    color: AppColors.saffronPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (story.reelAudioTitle != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.music_note_rounded,
                              color: AppColors.peacockTeal, size: 13),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              story.reelAudioTitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.peacockTeal,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildCardAction({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.darkSlate,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
