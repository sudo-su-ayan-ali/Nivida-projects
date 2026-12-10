import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../domain/models/yatra_story_model.dart';
import '../controllers/community_controller.dart';
import '../widgets/instagram_reel_webview.dart';

/// Full-screen vertical swipeable Reels / Shorts / Spotlight feed.
class ReelsFeedScreen extends ConsumerStatefulWidget {
  const ReelsFeedScreen({super.key});

  @override
  ConsumerState<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends ConsumerState<ReelsFeedScreen> {
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(communityControllerProvider);
    final controller = ref.read(communityControllerProvider.notifier);

    final reels = state.stories
        .where((s) => s.mediaType == 'reel' || s.mediaType == 'snap')
        .toList();
    final feedItems = reels.isNotEmpty ? reels : state.stories;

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
                const Icon(Icons.video_library_outlined,
                    size: 56, color: AppColors.subtleGrey),
                const SizedBox(height: 12),
                const Text(
                  'No Sacred Reels yet',
                  style: TextStyle(
                    color: AppColors.darkSlate,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Be the first yatri to share a devotional reel or snap!',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.subtleGrey, fontSize: 13),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: () => context.push('/community/upload-photo'),
                  icon: const Icon(Icons.add_a_photo_rounded),
                  label: const Text('Post Reel / Snap'),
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

    return ColoredBox(
      color: AppColors.templeStoneSurface,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: feedItems.length,
            itemBuilder: (context, index) {
              final story = feedItems[index];
              final isLiked = state.likedStoryIds.contains(story.id);
              return _ReelPageItem(
                story: story,
                isLiked: isLiked,
                onLikeToggle: () => controller.toggleLike(story.id),
                onAddComment: (authorName, text) => controller.addComment(
                  storyId: story.id,
                  authorName: authorName,
                  text: text,
                ),
              );
            },
          ),
          // Top floating bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite.withAlpha(235),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.stoneBorder),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.darkSlate.withAlpha(20),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_circle_fill_rounded,
                              color: AppColors.saffronPrimary, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Yatra Reels',
                            style: TextStyle(
                              color: AppColors.darkSlate,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.pureWhite.withAlpha(235),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.stoneBorder),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.darkSlate.withAlpha(20),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        constraints: const BoxConstraints.tightFor(
                            width: 38, height: 38),
                        padding: EdgeInsets.zero,
                        tooltip: 'Post Reel / Snap',
                        icon: const Icon(Icons.add_rounded,
                            color: AppColors.saffronPrimary, size: 22),
                        onPressed: () =>
                            context.push('/community/upload-photo'),
                      ),
                    ),
                  ],
                ),
              ),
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
  final VoidCallback onLikeToggle;
  final void Function(String authorName, String text) onAddComment;

  const _ReelPageItem({
    required this.story,
    required this.isLiked,
    required this.onLikeToggle,
    required this.onAddComment,
  });

  @override
  State<_ReelPageItem> createState() => _ReelPageItemState();
}

class _ReelPageItemState extends State<_ReelPageItem> {
  bool _isPlaying = true;
  bool _showHeart = false;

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
    final shareText =
        '🙏 Watch this sacred ${story.mediaType.toUpperCase()} on Bharat Yatra:\n'
        '"${story.title}"\n'
        'Destination: ${story.targetDestination}\n'
        'By: ${story.authorName}';
    Clipboard.setData(ClipboardData(text: shareText));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied reel link for ${story.targetDestination}!'),
        backgroundColor: AppColors.saffronPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final isReel = story.mediaType == 'reel';

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: isInstagramUrl(story.photoUrl)
          ? null
          : () => setState(() => _isPlaying = !_isPlaying),
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isInstagramUrl(story.photoUrl))
            InstagramReelWebView(url: story.photoUrl!)
          else if (story.photoUrl != null && story.photoUrl!.isNotEmpty)
            Image.network(
              story.photoUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  Container(color: AppColors.templeStoneSurface),
            )
          else
            Container(color: AppColors.templeStoneSurface),

          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.templeStoneSurface.withAlpha(60),
                  Colors.transparent,
                  AppColors.templeStoneSurface.withAlpha(235),
                ],
                stops: const [0.0, 0.45, 1.0],
              ),
            ),
          ),

          if (_showHeart)
            const Center(
              child: Icon(
                Icons.favorite_rounded,
                color: Colors.redAccent,
                size: 92,
              ),
            ),

          Center(
            child: AnimatedOpacity(
              opacity: _isPlaying ? 0.0 : 0.85,
              duration: const Duration(milliseconds: 220),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),

          // Right-side vertical action bar
          Positioned(
            bottom: 0,
            right: 12,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildActionPill(
                      icon: widget.isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: widget.isLiked
                          ? AppColors.errorRed
                          : AppColors.darkSlate,
                      label: '${story.likesCount}',
                      onTap: widget.onLikeToggle,
                    ),
                    const SizedBox(height: 14),
                    _buildActionPill(
                      icon: Icons.chat_bubble_outline_rounded,
                      color: AppColors.darkSlate,
                      label: '${story.comments.length}',
                      onTap: _openCommentsSheet,
                    ),
                    const SizedBox(height: 14),
                    _buildActionPill(
                      icon: Icons.share_rounded,
                      color: AppColors.peacockTeal,
                      label: 'Share',
                      onTap: _handleShare,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom-left metadata & caption
          Positioned(
            bottom: 0,
            left: 14,
            right: 82,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.pureWhite.withAlpha(235),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.stoneBorder),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.darkSlate.withAlpha(18),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: AppColors.saffronPrimary,
                        child: Text(
                          story.authorName.isNotEmpty
                              ? story.authorName[0].toUpperCase()
                              : 'Y',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          story.authorName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.darkSlate,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      if (story.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded,
                            size: 14, color: AppColors.satvikGreen),
                      ],
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isReel
                              ? AppColors.saffronPrimary
                              : AppColors.peacockTeal,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          story.targetDestination,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    story.title,
                    style: const TextStyle(
                      color: AppColors.darkSlate,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    story.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.subtleGrey,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                  if (story.reelAudioTitle != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.peacockTeal.withAlpha(20),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.music_note_rounded,
                              color: AppColors.peacockTeal, size: 13),
                          const SizedBox(width: 6),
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
                    ),
                  ],
                ],
              ),
            ),
          ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionPill({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.pureWhite.withAlpha(235),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.stoneBorder),
              boxShadow: [
                BoxShadow(
                  color: AppColors.darkSlate.withAlpha(20),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: AppColors.pureWhite.withAlpha(210),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.darkSlate,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
