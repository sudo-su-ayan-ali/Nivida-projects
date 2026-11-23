import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../domain/models/yatra_story_model.dart';

class ReelPlayerSheet extends StatefulWidget {
  final YatraStoryModel story;

  const ReelPlayerSheet({super.key, required this.story});

  @override
  State<ReelPlayerSheet> createState() => _ReelPlayerSheetState();
}

class _ReelPlayerSheetState extends State<ReelPlayerSheet> {
  bool _isPlaying = true;
  late int _likes;
  bool _isLiked = false;

  @override
  void initState() {
    super.initState();
    _likes = widget.story.likesCount;
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final isReel = story.mediaType == 'reel';

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background simulated full video / image
          if (story.photoUrl != null && story.photoUrl!.isNotEmpty)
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

          // Play / Pause Indicator in Center
          Center(
            child: GestureDetector(
              onTap: () => setState(() => _isPlaying = !_isPlaying),
              child: AnimatedOpacity(
                opacity: _isPlaying ? 0.0 : 0.8,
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
            right: 16,
            child: Column(
              children: [
                IconButton(
                  icon: Icon(
                    _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _isLiked ? Colors.red : Colors.white,
                    size: 32,
                  ),
                  onPressed: () {
                    setState(() {
                      _isLiked = !_isLiked;
                      _likes += _isLiked ? 1 : -1;
                    });
                  },
                ),
                Text(
                  '$_likes',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 28),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Darshan comments opened! Jai Mata Di 🙏'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                const Text('Share', style: TextStyle(color: Colors.white, fontSize: 12)),
                const SizedBox(height: 16),
                IconButton(
                  icon: const Icon(Icons.share_rounded, color: Colors.white, size: 28),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Sacred reel link copied for ${story.targetDestination}!'),
                        backgroundColor: AppColors.saffronPrimary,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Bottom Content & Author Metadata
          Positioned(
            bottom: 30,
            left: 20,
            right: 80,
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
                              Text(
                                story.authorName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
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
                const SizedBox(height: 12),

                // Title & Content
                Text(
                  story.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  story.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),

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
                        const Icon(Icons.music_note_rounded, color: Colors.white, size: 14),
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
    );
  }
}
