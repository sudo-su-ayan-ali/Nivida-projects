import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../social/data/services/social_features_service.dart';
import '../../domain/models/yatra_vlog_model.dart';
import 'vlog_player_screen.dart';

/// YouTube-style Library hub for Multi-Day Playlists, Official Temple Live
/// Streams, Watch Later queue, and Watch History.
class YoutubeLibraryScreen extends StatefulWidget {
  final int initialTab;

  const YoutubeLibraryScreen({super.key, this.initialTab = 0});

  @override
  State<YoutubeLibraryScreen> createState() => _YoutubeLibraryScreenState();
}

class _YoutubeLibraryScreenState extends State<YoutubeLibraryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<WatchHistoryItem> _watchLater = [];
  List<WatchHistoryItem> _history = [];
  bool _loading = true;

  static const _officialLiveStreams = [
    (
      name: 'Ambaji Shaktipeeth Official Trust',
      location: 'Ambaji, Gujarat',
      url: 'https://www.ambajitemple.in',
      youtubeQuery: 'https://www.youtube.com/@AmbajiTempleOfficial',
    ),
    (
      name: 'Somnath Jyotirlinga Official Darshan',
      location: 'Prabhas Patan, Gujarat',
      url: 'https://somnath.org',
      youtubeQuery: 'https://www.youtube.com/@SomnathTempleOfficial',
    ),
    (
      name: 'Shri Kashi Vishwanath Dham Trust',
      location: 'Varanasi, Uttar Pradesh',
      url: 'https://shrikashivishwanath.org',
      youtubeQuery: 'https://www.youtube.com/@ShriKashiVishwanathTrust',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final later = await SocialFeaturesService.fetchWatchHistory(
      onlyWatchLater: true,
    );
    final hist = await SocialFeaturesService.fetchWatchHistory();
    if (!mounted) return;
    setState(() {
      _watchLater = later;
      _history = hist;
      _loading = false;
    });
  }

  void _openVlogItem({
    required String id,
    required String title,
    required String creator,
    required String destination,
    required String thumbnailUrl,
    required String youtubeUrl,
    String duration = '12:00',
  }) {
    final vlog = YatraVlogModel(
      id: id,
      title: title,
      creatorName: creator,
      creatorAvatarInitial:
          creator.isNotEmpty ? creator[0].toUpperCase() : 'Y',
      destinationName: destination,
      category: 'temple',
      duration: duration,
      viewsLabel: 'Yatra Series',
      publishedAgo: 'Curated',
      thumbnailUrl: thumbnailUrl,
      youtubeUrl: youtubeUrl,
      description: title,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VlogPlayerScreen(
          initialVlog: vlog,
          relatedVlogs: YatraVlogModel.curatedVlogs,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: AppBar(
        title: const Text(
          'Yatra Video Hub',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.saffronPrimary,
          unselectedLabelColor: AppColors.subtleGrey,
          indicatorColor: AppColors.saffronPrimary,
          tabs: const [
            Tab(text: 'Playlists'),
            Tab(text: 'Official Live'),
            Tab(text: 'Watch Later'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Playlists / Multi-Day Yatra Series
          ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: SocialFeaturesService.curatedPlaylists.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final pl = SocialFeaturesService.curatedPlaylists[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.pureWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.stoneBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.playlist_play_rounded,
                            color: AppColors.saffronPrimary, size: 26),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            pl.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: AppColors.darkSlate,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pl.description,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.subtleGrey,
                      ),
                    ),
                    const Divider(height: 18),
                    ...pl.items.map(
                      (item) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            item.thumbnailUrl,
                            width: 72,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const Icon(Icons.ondemand_video),
                          ),
                        ),
                        title: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${item.creatorName} • ${item.duration}',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.play_arrow_rounded,
                            color: AppColors.saffronPrimary),
                        onTap: () => _openVlogItem(
                          id: item.vlogId,
                          title: item.title,
                          creator: item.creatorName,
                          destination: pl.circuit,
                          thumbnailUrl: item.thumbnailUrl,
                          youtubeUrl: item.youtubeUrl,
                          duration: item.duration,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // 2. Official Temple Live Streams (Verified Trust Portals)
          ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: _officialLiveStreams.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final stream = _officialLiveStreams[index];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.pureWhite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.stoneBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.satvikGreen.withAlpha(24),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Official Trust Source',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.satvikGreen,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          stream.location,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.subtleGrey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      stream.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkSlate,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => launchUrl(
                              Uri.parse(stream.youtubeQuery),
                              mode: LaunchMode.externalApplication,
                            ),
                            icon: const Icon(Icons.live_tv_rounded, size: 18),
                            label: const Text('Open Official Stream'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => launchUrl(
                            Uri.parse(stream.url),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: const Text('Trust Portal'),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          // 3. Watch Later
          _buildHistoryList(_watchLater, emptyMsg: 'No videos in Watch Later.'),

          // 4. Watch History
          _buildHistoryList(_history, emptyMsg: 'No watch history yet.'),
        ],
      ),
    );
  }

  Widget _buildHistoryList(
    List<WatchHistoryItem> items, {
    required String emptyMsg,
  }) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (items.isEmpty) {
      return Center(
        child: Text(emptyMsg, style: const TextStyle(color: AppColors.subtleGrey)),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          decoration: BoxDecoration(
            color: AppColors.pureWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.stoneBorder),
          ),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                item.thumbnailUrl,
                width: 72,
                height: 46,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.ondemand_video),
              ),
            ),
            title: Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            subtitle: Text(
              '${item.creatorName} • ${item.destinationName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5),
            ),
            onTap: () => _openVlogItem(
              id: item.vlogId,
              title: item.title,
              creator: item.creatorName,
              destination: item.destinationName,
              thumbnailUrl: item.thumbnailUrl,
              youtubeUrl: item.youtubeUrl,
            ),
          ),
        );
      },
    );
  }
}
