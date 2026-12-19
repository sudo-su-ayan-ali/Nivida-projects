import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/media_url_helper.dart';
import '../../../messaging/presentation/widgets/share_to_dm_sheet.dart';
import '../../../social/presentation/screens/public_profile_screen.dart';
import '../../../social/presentation/screens/saved_collections_screen.dart';
import '../../domain/models/yatra_story_model.dart';
import '../controllers/community_controller.dart';
import '../widgets/in_app_reel_player.dart';

/// Instagram-style full-screen vertical swipeable Reels / Shorts viewer
/// launched from Explore, Search, or Creator Profile grids.
class VerticalReelsViewerScreen extends ConsumerStatefulWidget {
  final List<YatraStoryModel> stories;
  final int initialIndex;

  const VerticalReelsViewerScreen({
    super.key,
    required this.stories,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<VerticalReelsViewerScreen> createState() =>
      _VerticalReelsViewerScreenState();
}

class _VerticalReelsViewerScreenState
    extends ConsumerState<VerticalReelsViewerScreen> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _showHeartOverlay = false;

  @override
  void initState() {
    super.initState();
    final safeIndex = widget.stories.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.stories.length - 1);
    _currentIndex = safeIndex;
    _pageController = PageController(initialPage: safeIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onDoubleTap(String storyId, bool isLiked) {
    if (!isLiked) {
      ref.read(communityControllerProvider.notifier).toggleLike(storyId);
    }
    setState(() => _showHeartOverlay = true);
    Future.delayed(const Duration(milliseconds: 650), () {
      if (mounted) setState(() => _showHeartOverlay = false);
    });
  }

  void _openCommentsSheet(YatraStoryModel story) {
    final commentCtrl = TextEditingController();
    final comments = List<YatraComment>.from(story.comments);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.55,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.stoneBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Comments (${comments.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: comments.isEmpty
                        ? const Center(
                            child: Text(
                              'No comments yet. Be the first!',
                              style: TextStyle(color: AppColors.subtleGrey),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(14),
                            itemCount: comments.length,
                            itemBuilder: (_, i) {
                              final c = comments[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 15,
                                      backgroundColor: AppColors.saffronPrimary
                                          .withAlpha(28),
                                      child: Text(
                                        c.authorName.isNotEmpty
                                            ? c.authorName[0].toUpperCase()
                                            : 'Y',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          color: AppColors.saffronPrimary,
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
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          Text(c.text,
                                              style: const TextStyle(
                                                  fontSize: 13)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: commentCtrl,
                            decoration: InputDecoration(
                              hintText: 'Add a comment...',
                              isDense: true,
                              filled: true,
                              fillColor: AppColors.templeStoneSurface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.send_rounded,
                              color: AppColors.saffronPrimary),
                          onPressed: () {
                            final text = commentCtrl.text.trim();
                            if (text.isEmpty) return;
                            final newC = YatraComment(
                              id: 'cmt-${DateTime.now().millisecondsSinceEpoch}',
                              authorName: 'Devotee Yatri',
                              text: text,
                              createdAt: DateTime.now(),
                            );
                            setSheetState(() => comments.add(newC));
                            ref
                                .read(communityControllerProvider.notifier)
                                .addComment(
                                  storyId: story.id,
                                  authorName: 'Devotee Yatri',
                                  text: text,
                                );
                            commentCtrl.clear();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openShareSheet(YatraStoryModel story) {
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
                Clipboard.setData(ClipboardData(
                  text:
                      '🙏 Watch "${story.title}" (${story.targetDestination}) on Bharat Yatra!',
                ));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Reel link copied!'),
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
    final communityState = ref.watch(communityControllerProvider);
    final stories = widget.stories;

    if (stories.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: const Text('Reels'),
        ),
        body: const Center(
          child: Text('No Reels available.', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: stories.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final baseStory = stories[index];
              final liveStory = communityState.stories
                      .where((s) => s.id == baseStory.id)
                      .firstOrNull ??
                  baseStory;
              final isLiked =
                  communityState.likedStoryIds.contains(liveStory.id);
              final resolved = MediaUrlHelper.resolveMediaUrls(
                rawVideoUrl: liveStory.videoUrl,
                rawPhotoUrl: liveStory.photoUrl,
                isReel: liveStory.mediaType == 'reel',
              );

              return Stack(
                fit: StackFit.expand,
                children: [
                  InAppReelPlayer(
                    key: ValueKey('reel-page-${liveStory.id}'),
                    videoUrl: resolved.videoUrl,
                    photoUrl: resolved.photoUrl,
                    isActive: index == _currentIndex,
                    isFullScreenOverlay: true,
                    onDoubleTap: () => _onDoubleTap(liveStory.id, isLiked),
                  ),

                  // Bottom readability gradient
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black38,
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black87,
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (_showHeartOverlay && index == _currentIndex)
                    const IgnorePointer(
                      child: Center(
                        child: Icon(
                          Icons.favorite_rounded,
                          color: Colors.redAccent,
                          size: 96,
                        ),
                      ),
                    ),

                  // Right-side Instagram Reels vertical actions
                  Positioned(
                    right: 12,
                    bottom: 60,
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _OverlayAction(
                            icon: isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isLiked ? Colors.redAccent : Colors.white,
                            label: '${liveStory.likesCount}',
                            onTap: () => ref
                                .read(communityControllerProvider.notifier)
                                .toggleLike(liveStory.id),
                          ),
                          const SizedBox(height: 18),
                          _OverlayAction(
                            icon: Icons.chat_bubble_outline_rounded,
                            color: Colors.white,
                            label: '${liveStory.comments.length}',
                            onTap: () => _openCommentsSheet(liveStory),
                          ),
                          const SizedBox(height: 18),
                          _OverlayAction(
                            icon: Icons.send_rounded,
                            color: Colors.white,
                            label: 'Share',
                            onTap: () => _openShareSheet(liveStory),
                          ),
                          const SizedBox(height: 18),
                          _OverlayAction(
                            icon: Icons.bookmark_border_rounded,
                            color: Colors.white,
                            label: 'Save',
                            onTap: () => SaveToBoardSheet.show(
                              context,
                              itemType: liveStory.mediaType,
                              itemRefId: liveStory.id,
                              title: liveStory.title,
                              subtitle: liveStory.targetDestination,
                              thumbnailUrl: liveStory.photoUrl,
                              mediaUrl:
                                  liveStory.videoUrl ?? liveStory.photoUrl,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom-left Creator Info + Caption
                  Positioned(
                    left: 14,
                    right: 76,
                    bottom: 60,
                    child: SafeArea(
                      top: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PublicProfileScreen(
                                    userId: liveStory.userId,
                                    fallbackName: liveStory.authorName,
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.saffronPrimary,
                                  child: Text(
                                    liveStory.authorName.isNotEmpty
                                        ? liveStory.authorName[0].toUpperCase()
                                        : 'Y',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    liveStory.authorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.verified_rounded,
                                    size: 14, color: AppColors.saffronPrimary),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            liveStory.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '📍 ${liveStory.targetDestination}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // Top Back + Reels Label
          Positioned(
            top: 8,
            left: 8,
            right: 16,
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Text(
                    'Reels',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _OverlayAction({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
