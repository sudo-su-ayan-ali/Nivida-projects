import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../controllers/community_controller.dart';
import '../widgets/reel_player_sheet.dart';
import '../../domain/models/yatra_story_model.dart';

class CommunityFeedScreen extends ConsumerWidget {
  final bool showAppBar;
  final String? initialDestination;

  const CommunityFeedScreen({
    super.key,
    this.showAppBar = true,
    this.initialDestination,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(communityControllerProvider);
    final controller = ref.read(communityControllerProvider.notifier);

    final destinations = [
      'All',
      'Ambaji',
      'Mount Abu',
      'Varanasi',
      'Somnath',
      'Dwarka',
      'Rishikesh',
      'Amritsar',
    ];

    final mediaFilters = [
      {'key': 'all', 'label': '🌟 All Posts', 'icon': Icons.grid_view_rounded},
      {'key': 'reel', 'label': '🎬 Reels & Videos', 'icon': Icons.play_circle_fill_rounded},
      {'key': 'snap', 'label': '📸 Sacred Snaps', 'icon': Icons.camera_alt_rounded},
      {'key': 'photo', 'label': '📖 Yatra Stories', 'icon': Icons.menu_book_rounded},
    ];

    final content = RefreshIndicator(
      onRefresh: () => controller.loadStories(),
      color: AppColors.saffronPrimary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // 1. Destination filter horizontal list
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 6),
              height: 48,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: destinations.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (ctx, index) {
                  final dest = destinations[index];
                  final isSelected = state.selectedDestination == dest;
                  return ChoiceChip(
                    label: Text(dest),
                    selected: isSelected,
                    selectedColor: AppColors.saffronPrimary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.darkSlate,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => controller.filterByDestination(dest),
                  );
                },
              ),
            ),
          ),

          // 2. Media Type filter chips (Reels, Snaps, Stories)
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.only(bottom: 6),
              height: 44,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: mediaFilters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (ctx, index) {
                  final item = mediaFilters[index];
                  final key = item['key'] as String;
                  final label = item['label'] as String;
                  final icon = item['icon'] as IconData;
                  final isSelected = state.selectedMediaType == key;

                  return FilterChip(
                    avatar: Icon(
                      icon,
                      size: 14,
                      color: isSelected ? Colors.white : AppColors.peacockTeal,
                    ),
                    label: Text(label),
                    selected: isSelected,
                    selectedColor: AppColors.peacockTeal,
                    checkmarkColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.darkSlate,
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                    ),
                    onSelected: (_) => controller.filterByMediaType(key),
                  );
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: Divider(height: 1)),

          // 3. Reels & Snaps Horizontal Showcase Carousel
          if (state.stories.any((s) => s.mediaType == 'reel' || s.mediaType == 'snap')) ...[
            SliverToBoxAdapter(
              child: _buildReelsTray(context, state.stories, controller),
            ),
            const SliverToBoxAdapter(child: Divider(height: 1)),
          ],

          // 4. Story Feed List / Loading / Empty
          if (state.isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.stories.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.auto_stories_outlined, size: 48, color: Colors.grey),
                      const SizedBox(height: 12),
                      const Text(
                        'No community stories or reels yet for this filter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey, fontSize: 15),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => context.push('/community/compose'),
                        icon: const Icon(Icons.edit_note_rounded),
                        label: const Text('Be First to Share a Story or Reel'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.saffronPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, index) {
                    final story = state.stories[index];
                    final isLiked = state.likedStoryIds.contains(story.id);
                    return _buildStoryCard(context, story, isLiked, controller);
                  },
                  childCount: state.stories.length,
                ),
              ),
            ),
        ],
      ),
    );

    if (!showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sacred Yatra Stories & Reviews'),
        backgroundColor: Colors.white,
        elevation: 0.5,
        actions: [
          IconButton(
            tooltip: 'Share Yatra Story',
            icon: const Icon(Icons.edit_note_rounded, color: AppColors.saffronPrimary),
            onPressed: () => context.push('/community/compose'),
          ),
          IconButton(
            tooltip: 'Upload Darshan Photo / Reel',
            icon: const Icon(Icons.add_a_photo_rounded, color: AppColors.peacockTeal),
            onPressed: () => context.push('/community/upload-photo'),
          ),
        ],
      ),
      body: content,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.saffronPrimary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Contribute', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _showQuickActionSheet(context),
      ),
    );
  }

  Widget _buildReelsTray(BuildContext context, List<YatraStoryModel> stories, CommunityController controller) {
    final reelsAndSnaps = stories.where((s) => s.mediaType == 'reel' || s.mediaType == 'snap').toList();
    if (reelsAndSnaps.isEmpty) return const SizedBox.shrink();

    return Container(
      color: AppColors.templeStoneSurface,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: Row(
              children: [
                const Icon(Icons.play_circle_fill_rounded, color: Colors.redAccent, size: 18),
                const SizedBox(width: 6),
                const Text(
                  'Trending Yatra Reels & Darshan Snaps',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.darkSlate),
                ),
                const Spacer(),
                Text(
                  '${reelsAndSnaps.length} videos',
                  style: const TextStyle(fontSize: 11, color: AppColors.subtleGrey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 160,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: reelsAndSnaps.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (ctx, index) {
                final item = reelsAndSnaps[index];
                return InkWell(
                  onTap: () {
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (c) => ReelPlayerSheet(
                        story: item,
                        onAddComment: (storyId, authorName, text) {
                          controller.addComment(
                            storyId: storyId,
                            authorName: authorName,
                            text: text,
                          );
                        },
                        onLikeToggle: () {
                          controller.toggleLike(item.id);
                        },
                      ),
                    );
                  },
                  child: Container(
                    width: 105,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(20),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item.photoUrl != null)
                          Image.network(
                            item.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(color: Colors.black87),
                          )
                        else
                          Container(color: Colors.black87),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withAlpha(200),
                              ],
                            ),
                          ),
                        ),
                        // Badge
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: item.mediaType == 'reel' ? Colors.redAccent : AppColors.peacockTeal,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item.mediaType == 'reel' ? Icons.play_arrow_rounded : Icons.camera_alt_rounded,
                                  size: 10,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  item.mediaType == 'reel' ? 'REEL' : 'SNAP',
                                  style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Title & views
                        Positioned(
                          bottom: 6,
                          left: 6,
                          right: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.remove_red_eye_outlined, size: 10, color: Colors.white70),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${item.viewsCount}',
                                    style: const TextStyle(color: Colors.white70, fontSize: 9),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryCard(
    BuildContext context,
    YatraStoryModel story,
    bool isLiked,
    CommunityController controller,
  ) {
    final isVideo = story.mediaType == 'reel' || story.mediaType == 'snap';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.saffronPrimary.withAlpha(30),
                  child: Text(
                    story.authorName.isNotEmpty ? story.authorName[0].toUpperCase() : 'Y',
                    style: const TextStyle(
                      color: AppColors.saffronPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              story.authorName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (story.isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified_rounded, size: 16, color: AppColors.satvikGreen),
                          ],
                        ],
                      ),
                      Text(
                        '${story.authorCity ?? "Devotee"} • ${story.targetDestination}',
                        style: const TextStyle(fontSize: 12, color: AppColors.subtleGrey),
                      ),
                    ],
                  ),
                ),
                // Rating stars
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.marigoldSecondary.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 16, color: AppColors.marigoldSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${story.rating}.0',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Photo or Reel with Play Overlay
          if (story.photoUrl != null && story.photoUrl!.isNotEmpty) ...[
            InkWell(
              onTap: () {
                if (isVideo) {
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (c) => ReelPlayerSheet(
                      story: story,
                      onAddComment: (storyId, authorName, text) {
                        controller.addComment(
                          storyId: storyId,
                          authorName: authorName,
                          text: text,
                        );
                      },
                      onLikeToggle: () {
                        controller.toggleLike(story.id);
                      },
                    ),
                  );
                }
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      story.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey.shade200,
                        child: const Center(child: Icon(Icons.broken_image_rounded, color: Colors.grey)),
                      ),
                    ),
                  ),
                  if (isVideo)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                    ),
                  // Bottom tag banner
                  Positioned(
                    bottom: 8,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withAlpha(160),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isVideo ? Icons.movie_creation_outlined : Icons.photo_camera_rounded,
                            color: Colors.white,
                            size: 13,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            story.mediaType.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (story.photoCaption != null && story.photoCaption!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  story.photoCaption!,
                  style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12, color: AppColors.subtleGrey),
                ),
              ),
          ],

          // Story Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  story.title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.darkSlate),
                ),
                const SizedBox(height: 8),
                Text(
                  story.content,
                  style: const TextStyle(fontSize: 14, height: 1.4, color: Color(0xFF333333)),
                ),
                if (story.reelAudioTitle != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.music_note_rounded, size: 14, color: AppColors.peacockTeal),
                      const SizedBox(width: 4),
                      Text(
                        story.reelAudioTitle!,
                        style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.peacockTeal),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Category chip
                    Chip(
                      label: Text(
                        story.category.replaceAll('_', ' ').toUpperCase(),
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    // Like button & count
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: isLiked ? Colors.red : AppColors.subtleGrey,
                            size: 20,
                          ),
                          onPressed: () => controller.toggleLike(story.id),
                        ),
                        Text(
                          '${story.likesCount}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickActionSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.videocam_rounded, color: Colors.redAccent),
                title: const Text('Record Sacred Reel / Snap Photo'),
                subtitle: const Text('Open camera to record a devotional reel, click photo, or select from gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/community/upload-photo');
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded, color: AppColors.saffronPrimary),
                title: const Text('Share Yatra Story / Review'),
                subtitle: const Text('Write personal experiences, darshan tips, and elder care insights'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/community/compose');
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.peacockTeal),
                title: const Text('Upload Sacred Darshan Photo or Reel'),
                subtitle: const Text('Share beautiful shrine architecture, reels, and snaps'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/community/upload-photo');
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
