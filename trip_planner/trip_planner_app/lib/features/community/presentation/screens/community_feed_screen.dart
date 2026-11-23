import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_colors.dart';
import '../controllers/community_controller.dart';
import '../../domain/models/yatra_story_model.dart';

class CommunityFeedScreen extends ConsumerWidget {
  const CommunityFeedScreen({super.key});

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
    ];

    final categories = {
      'all': 'All Contributions',
      'story': '📖 Stories',
      'darshan_tip': '💡 Tips',
      'elder_guidance': '🧓 Elder Care',
      'ritual_review': '🪔 Reviews',
    };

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
            tooltip: 'Upload Darshan Photo',
            icon: const Icon(Icons.add_a_photo_rounded, color: AppColors.peacockTeal),
            onPressed: () => context.push('/community/upload-photo'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Destination filter chips
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8),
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
                  selectedColor: AppColors.saffronPrimary.withAlpha(40),
                  onSelected: (_) => controller.filterByDestination(dest),
                );
              },
            ),
          ),

          // Category filter chips
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 8),
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (ctx, index) {
                final entry = categories.entries.elementAt(index);
                final isSelected = state.selectedCategory == entry.key;
                return FilterChip(
                  label: Text(entry.value),
                  selected: isSelected,
                  selectedColor: AppColors.peacockTeal.withAlpha(40),
                  onSelected: (_) => controller.filterByCategory(entry.key),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // Story Feed List
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : state.stories.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.auto_stories_outlined, size: 48, color: Colors.grey),
                            const SizedBox(height: 12),
                            const Text(
                              'No community stories yet for this filter.',
                              style: TextStyle(color: Colors.grey, fontSize: 15),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => context.push('/community/compose'),
                              icon: const Icon(Icons.edit_note_rounded),
                              label: const Text('Be First to Share a Story'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.saffronPrimary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => controller.loadStories(),
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: state.stories.length,
                          itemBuilder: (ctx, index) {
                            final story = state.stories[index];
                            final isLiked = state.likedStoryIds.contains(story.id);
                            return _buildStoryCard(context, story, isLiked, controller);
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.saffronPrimary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Contribute', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () => _showQuickActionSheet(context),
      ),
    );
  }

  Widget _buildStoryCard(
    BuildContext context,
    YatraStoryModel story,
    bool isLiked,
    CommunityController controller,
  ) {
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

          // Optional Photo
          if (story.photoUrl != null && story.photoUrl!.isNotEmpty) ...[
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
                leading: const Icon(Icons.edit_note_rounded, color: AppColors.saffronPrimary),
                title: const Text('Share Yatra Story / Review'),
                subtitle: const Text('Write personal experiences, darshan tips, and elder care insights'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/community/compose');
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded, color: AppColors.peacockTeal),
                title: const Text('Upload Sacred Darshan Photo'),
                subtitle: const Text('Share beautiful shrine architecture and ghat views'),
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
