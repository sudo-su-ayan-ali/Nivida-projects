import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../app/theme/app_colors.dart';
import '../../domain/models/yatra_story_model.dart';
import 'instagram_reel_webview.dart';

class ReelPlayerSheet extends StatefulWidget {
  final YatraStoryModel story;
  final void Function(String storyId, String authorName, String text)? onAddComment;
  final VoidCallback? onLikeToggle;

  const ReelPlayerSheet({
    super.key,
    required this.story,
    this.onAddComment,
    this.onLikeToggle,
  });

  @override
  State<ReelPlayerSheet> createState() => _ReelPlayerSheetState();
}

class _ReelPlayerSheetState extends State<ReelPlayerSheet> {
  bool _isPlaying = true;
  late int _likes;
  bool _isLiked = false;
  late List<YatraComment> _comments;
  bool _showHeartAnimation = false;

  @override
  void initState() {
    super.initState();
    _likes = widget.story.likesCount;
    _comments = List.from(widget.story.comments);
  }

  void _handleLike() {
    setState(() {
      _isLiked = !_isLiked;
      _likes += _isLiked ? 1 : -1;
      if (_isLiked) {
        _showHeartAnimation = true;
      }
    });
    widget.onLikeToggle?.call();
    if (_showHeartAnimation) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) {
          setState(() => _showHeartAnimation = false);
        }
      });
    }
  }

  void _openCommentsModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        final commentInputController = TextEditingController();
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                height: MediaQuery.of(ctx).size.height * 0.65,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    // Handle & Header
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
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Darshan Comments (${_comments.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.darkSlate,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 20),
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    // Comments List
                    Expanded(
                      child: _comments.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.chat_bubble_outline_rounded,
                                      size: 40, color: Colors.grey.shade400),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'No comments yet.\nBe the first to share blessings!',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.grey, fontSize: 13),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              itemCount: _comments.length,
                              separatorBuilder: (_, _) => const Divider(height: 16),
                              itemBuilder: (c, idx) {
                                final comment = _comments[idx];
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundColor: AppColors.saffronPrimary.withAlpha(30),
                                      child: Text(
                                        comment.authorName.isNotEmpty
                                            ? comment.authorName[0].toUpperCase()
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
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            comment.authorName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            comment.text,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: Colors.black87,
                                              height: 1.3,
                                            ),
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
                    // Comment input bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: commentInputController,
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                hintText: 'Write a spiritual comment...',
                                hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                            icon: const Icon(Icons.send_rounded, color: AppColors.saffronPrimary),
                            onPressed: () {
                              final text = commentInputController.text.trim();
                              if (text.isEmpty) return;

                              final newComment = YatraComment(
                                id: 'cmt-${DateTime.now().millisecondsSinceEpoch}',
                                authorName: 'Devotee Yatri',
                                text: text,
                                createdAt: DateTime.now(),
                              );

                              setSheetState(() {
                                _comments.add(newComment);
                              });
                              setState(() {});

                              widget.onAddComment?.call(
                                widget.story.id,
                                'Devotee Yatri',
                                text,
                              );

                              commentInputController.clear();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Comment posted! Jai Mata Di 🙏'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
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
        'By: ${story.authorName}\n'
        'Plan your holy pilgrimage with Bharat Yatra!';

    Clipboard.setData(ClipboardData(text: shareText));

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.share_rounded, color: AppColors.saffronPrimary),
                    const SizedBox(width: 8),
                    const Text(
                      'Share Sacred Experience',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.templeStoneSurface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.stoneBorder),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: AppColors.satvikGreen, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Share link & details copied to clipboard!',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildShareTarget(
                      icon: Icons.chat_rounded,
                      color: const Color(0xFF25D366),
                      label: 'WhatsApp',
                      onTap: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied! Paste into WhatsApp to share blessings.'),
                            backgroundColor: AppColors.satvikGreen,
                          ),
                        );
                      },
                    ),
                    _buildShareTarget(
                      icon: Icons.send_rounded,
                      color: const Color(0xFF0088CC),
                      label: 'Telegram',
                      onTap: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied! Paste into Telegram.'),
                            backgroundColor: AppColors.satvikGreen,
                          ),
                        );
                      },
                    ),
                    _buildShareTarget(
                      icon: Icons.copy_rounded,
                      color: AppColors.saffronPrimary,
                      label: 'Copy Text',
                      onTap: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Yatra reel link copied to clipboard!'),
                            backgroundColor: AppColors.saffronPrimary,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildShareTarget({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withAlpha(30),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final isReel = story.mediaType == 'reel';

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: const BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: isInstagramUrl(story.photoUrl)
            ? null
            : () => setState(() => _isPlaying = !_isPlaying),
        onDoubleTap: _handleLike,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background simulated full video / image or Instagram WebView
            if (isInstagramUrl(story.photoUrl))
              InstagramReelWebView(url: story.photoUrl!)
            else if (story.photoUrl != null && story.photoUrl!.isNotEmpty)
              Image.network(
                story.photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(color: Colors.black87),
              )
            else
              Container(color: Colors.black87),

            // Gradient Overlay
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withAlpha(120),
                    Colors.transparent,
                    Colors.black.withAlpha(220),
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),

            // Double-tap heart animation
            if (_showHeartAnimation)
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0.5, end: 1.2),
                  duration: const Duration(milliseconds: 400),
                  builder: (context, scale, child) {
                    return Transform.scale(
                      scale: scale,
                      child: const Icon(
                        Icons.favorite_rounded,
                        color: Colors.redAccent,
                        size: 90,
                      ),
                    );
                  },
                ),
              ),

            // Play / Pause Indicator in Center
            Center(
              child: AnimatedOpacity(
                opacity: _isPlaying ? 0.0 : 0.85,
                duration: const Duration(milliseconds: 250),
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

            // Top Header Bar
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isReel ? Colors.redAccent : AppColors.peacockTeal,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isReel ? Icons.play_circle_fill_rounded : Icons.camera_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isReel ? 'YATRA REEL' : 'SACRED SNAP',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '• ${story.targetDestination}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Right Side Action Buttons (Reels Style)
            Positioned(
              bottom: 40,
              right: 12,
              child: Column(
                children: [
                  // Like
                  IconButton(
                    icon: Icon(
                      _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: _isLiked ? Colors.red : Colors.white,
                      size: 32,
                    ),
                    onPressed: _handleLike,
                  ),
                  Text(
                    '$_likes',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  // Comments
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 28),
                    onPressed: _openCommentsModal,
                  ),
                  Text(
                    '${_comments.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  // Share
                  IconButton(
                    icon: const Icon(Icons.share_rounded, color: Colors.white, size: 28),
                    onPressed: _handleShare,
                  ),
                  const Text('Share', style: TextStyle(color: Colors.white, fontSize: 11)),
                ],
              ),
            ),

            // Bottom Content & Author Metadata
            Positioned(
              bottom: 24,
              left: 16,
              right: 84,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author row
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.saffronPrimary,
                        child: Text(
                          story.authorName.isNotEmpty ? story.authorName[0].toUpperCase() : 'Y',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    story.authorName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                if (story.isVerified) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.verified_rounded, size: 14, color: AppColors.satvikGreen),
                                ],
                              ],
                            ),
                            Text(
                              story.authorCity ?? 'Yatri',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Title & Content
                  Text(
                    story.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    story.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Audio track badge
                  if (story.reelAudioTitle != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(40),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.music_note_rounded, color: Colors.white, size: 13),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              story.reelAudioTitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ),
                        ],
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
