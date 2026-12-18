import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../messaging/presentation/widgets/share_to_dm_sheet.dart';
import '../../data/services/social_features_service.dart';
import '../screens/public_profile_screen.dart';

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
  bool _isPaused = false;
  bool _showHeartBurst = false;
  final Set<String> _likedIds = {};
  final Map<String, int> _extraLikes = {};
  final Map<String, List<EphemeralStoryComment>> _commentsByStory = {};
  final TextEditingController _commentCtrl = TextEditingController();
  final FocusNode _commentFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _commentFocus.addListener(() {
      _setPaused(_commentFocus.hasFocus);
    });
    _loadCommentsForCurrent();
    _startProgress();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _commentCtrl.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  void _setPaused(bool paused) {
    if (_isPaused != paused && mounted) {
      setState(() => _isPaused = paused);
    }
  }

  Future<void> _loadCommentsForCurrent() async {
    final story = widget.stories[_currentIndex];
    if (_commentsByStory.containsKey(story.id)) return;
    final list =
        await SocialFeaturesService.fetchEphemeralStoryComments(story.id);
    if (!mounted) return;
    setState(() {
      _commentsByStory[story.id] = list;
    });
  }

  void _startProgress() {
    _timer?.cancel();
    _progress = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      if (!mounted || _isPaused) return;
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
      _loadCommentsForCurrent();
      _startProgress();
    } else {
      Navigator.of(context).pop();
    }
  }

  void _prev() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _loadCommentsForCurrent();
      _startProgress();
    }
  }

  void _toggleLike(EphemeralStoryItem story) {
    final already = _likedIds.contains(story.id);
    setState(() {
      if (already) {
        _likedIds.remove(story.id);
        _extraLikes[story.id] = (_extraLikes[story.id] ?? 0) - 1;
      } else {
        _likedIds.add(story.id);
        _extraLikes[story.id] = (_extraLikes[story.id] ?? 0) + 1;
        _showHeartBurst = true;
      }
    });
    if (!already) {
      SocialFeaturesService.likeEphemeralStory(story.id);
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _showHeartBurst = false);
      });
    }
  }

  Future<void> _submitComment(EphemeralStoryItem story) async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    final user = ref.read(currentUserProvider);
    final authorName = user?.fullName?.isNotEmpty == true
        ? user!.fullName!
        : (user?.email?.split('@').first ?? 'Yatri');
    _commentCtrl.clear();
    _commentFocus.unfocus();

    final created = await SocialFeaturesService.addEphemeralStoryComment(
      storyId: story.id,
      authorName: authorName,
      text: text,
    );
    if (!mounted || created == null) return;
    setState(() {
      _commentsByStory.putIfAbsent(story.id, () => []).add(created);
    });
  }

  Future<void> _openPublicCommentsSheet(EphemeralStoryItem story) async {
    _setPaused(true);
    final sheetCtrl = TextEditingController();
    final comments = List<EphemeralStoryComment>.from(
      _commentsByStory[story.id] ?? const [],
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                      'Public Story Comments (${comments.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: comments.isEmpty
                        ? const Center(
                            child: Text(
                              'No public comments yet. Say Jai Ambe or ask a tip!',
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
                                        c.authorName[0].toUpperCase(),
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
                            controller: sheetCtrl,
                            decoration: InputDecoration(
                              hintText: 'Add a public comment...',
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
                          onPressed: () async {
                            final text = sheetCtrl.text.trim();
                            if (text.isEmpty) return;
                            final user = ref.read(currentUserProvider);
                            final authorName =
                                user?.fullName?.isNotEmpty == true
                                    ? user!.fullName!
                                    : (user?.email?.split('@').first ??
                                        'Yatri');
                            sheetCtrl.clear();
                            final created = await SocialFeaturesService
                                .addEphemeralStoryComment(
                              storyId: story.id,
                              authorName: authorName,
                              text: text,
                            );
                            if (created != null) {
                              setSheetState(() => comments.add(created));
                              if (mounted) {
                                setState(() {
                                  _commentsByStory
                                      .putIfAbsent(story.id, () => [])
                                      .add(created);
                                });
                              }
                            }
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
    _setPaused(false);
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.stories[_currentIndex];
    final isLiked = _likedIds.contains(story.id);
    final likeCount = story.likesCount + (_extraLikes[story.id] ?? 0);
    final storyComments = _commentsByStory[story.id] ?? const [];
    final recentPreview = storyComments.length > 2
        ? storyComments.sublist(storyComments.length - 2)
        : storyComments;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onLongPressStart: (_) => _setPaused(true),
        onLongPressEnd: (_) => _setPaused(false),
        onDoubleTap: () => _toggleLike(story),
        onTapUp: (details) {
          if (_commentFocus.hasFocus) {
            _commentFocus.unfocus();
            return;
          }
          final width = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx < width * 0.35) {
            _prev();
          } else {
            _next();
          }
        },
        child: SafeArea(
          child: Column(
            children: [
              // Story Frame (rounded Instagram-style card)
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        story.mediaUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child:
                              Icon(Icons.broken_image, color: Colors.white54),
                        ),
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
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
                      if (_showHeartBurst)
                        const Center(
                          child: Icon(
                            Icons.favorite_rounded,
                            color: Colors.redAccent,
                            size: 92,
                          ),
                        ),

                      // Top Progress Bars + Author Header
                      Positioned(
                        top: 10,
                        left: 12,
                        right: 12,
                        child: Column(
                          children: [
                            Row(
                              children:
                                  List.generate(widget.stories.length, (i) {
                                final val = i < _currentIndex
                                    ? 1.0
                                    : (i == _currentIndex ? _progress : 0.0);
                                return Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 2),
                                    height: 2.8,
                                    child: LinearProgressIndicator(
                                      value: val.clamp(0.0, 1.0),
                                      backgroundColor: Colors.white30,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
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
                                Expanded(
                                  child: InkWell(
                                    onTap: () {
                                      _setPaused(true);
                                      Navigator.of(context)
                                          .push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  PublicProfileScreen(
                                                userId: story.userId.isNotEmpty
                                                    ? story.userId
                                                    : null,
                                                fallbackName: story.authorName,
                                              ),
                                            ),
                                          )
                                          .then((_) => _setPaused(false));
                                    },
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor:
                                              AppColors.saffronPrimary,
                                          child: Text(
                                            story.authorName[0].toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            story.destination?.isNotEmpty ==
                                                    true
                                                ? '${story.authorName} • ${story.destination}'
                                                : story.authorName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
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
                                      style: TextStyle(
                                          color: Colors.white, fontSize: 10),
                                    ),
                                  ),
                                IconButton(
                                  icon: const Icon(Icons.close,
                                      color: Colors.white),
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Caption + Floating Public Comments Preview
                      Positioned(
                        bottom: 14,
                        left: 14,
                        right: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (recentPreview.isNotEmpty)
                              GestureDetector(
                                onTap: () => _openPublicCommentsSheet(story),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: recentPreview
                                      .map(
                                        (c) => Container(
                                          margin:
                                              const EdgeInsets.only(bottom: 5),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: Colors.black54,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Text(
                                            '${c.authorName}: ${c.text}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            if (story.caption?.isNotEmpty == true) ...[
                              const SizedBox(height: 6),
                              Text(
                                story.caption!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Instagram Stories Bottom Bar: Comment Bar + Like + Public Comments + Share
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: Colors.white38, width: 1.2),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentCtrl,
                                focusNode: _commentFocus,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14),
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _submitComment(story),
                                decoration: const InputDecoration(
                                  hintText: 'Comment publicly...',
                                  hintStyle: TextStyle(
                                      color: Colors.white60, fontSize: 13.5),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.zero,
                                  isDense: true,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _submitComment(story),
                              child: const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => _toggleLike(story),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isLiked ? Colors.redAccent : Colors.white,
                            size: 26,
                          ),
                          if (likeCount > 0)
                            Text(
                              '$likeCount',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () => _openPublicCommentsSheet(story),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.mode_comment_outlined,
                            color: Colors.white,
                            size: 24,
                          ),
                          if (storyComments.isNotEmpty)
                            Text(
                              '${storyComments.length}',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () async {
                        _setPaused(true);
                        await ShareToDmSheet.show(
                          context,
                          title: story.caption?.isNotEmpty == true
                              ? story.caption!
                              : '${story.authorName} Story',
                          mediaUrl: story.mediaUrl,
                        );
                        _setPaused(false);
                      },
                      child: const Icon(
                        Icons.send_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
