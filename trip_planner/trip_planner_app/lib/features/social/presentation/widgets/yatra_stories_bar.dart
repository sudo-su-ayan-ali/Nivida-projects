import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/services/social_features_service.dart';

/// Instagram-style 24-hour Yatra Stories ring bar + full-screen tap-through viewer.
class YatraStoriesBar extends StatefulWidget {
  const YatraStoriesBar({super.key});

  @override
  State<YatraStoriesBar> createState() => _YatraStoriesBarState();
}

class _YatraStoriesBarState extends State<YatraStoriesBar> {
  List<EphemeralStoryItem> _stories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await SocialFeaturesService.fetchActiveStories();
    if (!mounted) return;
    setState(() {
      _stories = items;
      _loading = false;
    });
  }

  void _openAddStorySheet() {
    final mediaCtrl = TextEditingController();
    final captionCtrl = TextEditingController();
    final destCtrl = TextEditingController();
    var closeFriendsOnly = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Add 24h Yatra Story',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkSlate,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: mediaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Photo / Image URL',
                    hintText: 'https://...',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: destinationCtrlOrNull(destCtrl),
                  decoration: const InputDecoration(
                    labelText: 'Destination (optional)',
                    hintText: 'e.g. Ambaji, Mount Abu',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: captionCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Update / Caption',
                    hintText: 'Live darshan queue, sunrise view...',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Close Friends / Family Group Only'),
                  activeThumbColor: AppColors.satvikGreen,
                  value: closeFriendsOnly,
                  onChanged: (v) => setSheetState(() => closeFriendsOnly = v),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    if (mediaCtrl.text.trim().isEmpty) return;
                    final ok = await SocialFeaturesService.postEphemeralStory(
                      mediaUrl: mediaCtrl.text,
                      caption: captionCtrl.text,
                      destination: destCtrl.text,
                      closeFriendsOnly: closeFriendsOnly,
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    if (ok) {
                      _load();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('24h Yatra Story posted!'),
                            backgroundColor: AppColors.satvikGreen,
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Share Story (24h)'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextEditingController destinationCtrlOrNull(TextEditingController c) => c;

  @override
  Widget build(BuildContext context) {
    if (_loading && _stories.isEmpty) {
      return const SizedBox(height: 92);
    }

    return SizedBox(
      height: 98,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        itemCount: _stories.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return GestureDetector(
              onTap: _openAddStorySheet,
              child: Column(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.saffronPrimary.withAlpha(24),
                      border: Border.all(
                        color: AppColors.saffronPrimary,
                        width: 1.8,
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: AppColors.saffronPrimary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Your Story',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkSlate,
                    ),
                  ),
                ],
              ),
            );
          }

          final story = _stories[index - 1];
          return GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _StoryViewerScreen(
                    stories: _stories,
                    initialIndex: index - 1,
                  ),
                ),
              );
            },
            child: SizedBox(
              width: 66,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: story.closeFriendsOnly
                            ? const [
                                AppColors.satvikGreen,
                                Color(0xFF34D399),
                              ]
                            : const [
                                AppColors.saffronPrimary,
                                AppColors.marigoldSecondary,
                              ],
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.pureWhite,
                      backgroundImage: NetworkImage(story.mediaUrl),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    story.authorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkSlate,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StoryViewerScreen extends ConsumerStatefulWidget {
  final List<EphemeralStoryItem> stories;
  final int initialIndex;

  const _StoryViewerScreen({
    required this.stories,
    required this.initialIndex,
  });

  @override
  ConsumerState<_StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends ConsumerState<_StoryViewerScreen> {
  late int _currentIndex;
  Timer? _timer;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _startProgress();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startProgress() {
    _timer?.cancel();
    _progress = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      if (!mounted) return;
      setState(() {
        _progress += 0.01;
        if (_progress >= 1.0) {
          _next();
        }
      });
    });
  }

  void _next() {
    if (_currentIndex < widget.stories.length - 1) {
      setState(() => _currentIndex++);
      _startProgress();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _prev() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _startProgress();
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_currentIndex];
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapUp: (details) {
          final width = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx < width * 0.35) {
            _prev();
          } else {
            _next();
          }
        },
        child: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                story.mediaUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(Icons.broken_image, color: Colors.white54),
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black54,
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black87,
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Column(
                  children: [
                    Row(
                      children: List.generate(widget.stories.length, (i) {
                        final val = i < _currentIndex
                            ? 1.0
                            : (i == _currentIndex ? _progress : 0.0);
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            height: 3,
                            child: LinearProgressIndicator(
                              value: val.clamp(0.0, 1.0),
                              backgroundColor: Colors.white30,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.saffronPrimary,
                          child: Text(
                            story.authorName[0].toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            story.destination?.isNotEmpty == true
                                ? '${story.authorName} • ${story.destination}'
                                : story.authorName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (story.closeFriendsOnly)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.satvikGreen,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Close Friends',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 10),
                            ),
                          ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (story.caption?.isNotEmpty == true)
                Positioned(
                  bottom: 28,
                  left: 16,
                  right: 16,
                  child: Text(
                    story.caption!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
