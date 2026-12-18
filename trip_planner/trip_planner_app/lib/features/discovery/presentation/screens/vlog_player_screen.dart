import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../community/presentation/widgets/in_app_reel_player.dart';
import '../../domain/models/yatra_vlog_model.dart';

/// YouTube-style in-app video watch screen for Explore vlogs.
class VlogPlayerScreen extends StatefulWidget {
  final YatraVlogModel initialVlog;
  final List<YatraVlogModel> relatedVlogs;

  const VlogPlayerScreen({
    super.key,
    required this.initialVlog,
    required this.relatedVlogs,
  });

  @override
  State<VlogPlayerScreen> createState() => _VlogPlayerScreenState();
}

class _VlogPlayerScreenState extends State<VlogPlayerScreen> {
  late YatraVlogModel _currentVlog;
  bool _isLiked = false;
  bool _isSaved = false;
  bool _isDescriptionExpanded = false;
  bool _isFullscreen = false;

  @override
  void initState() {
    super.initState();
    _currentVlog = widget.initialVlog;
  }

  void _selectVlog(YatraVlogModel vlog) {
    setState(() {
      _currentVlog = vlog;
      _isLiked = false;
      _isSaved = false;
      _isDescriptionExpanded = false;
    });
  }

  void _shareVlog() {
    final text =
        '🎬 Watch "${_currentVlog.title}" (${_currentVlog.destinationName}) on Bharat Yatra:\n${_currentVlog.youtubeUrl}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Video link copied to clipboard!'),
        backgroundColor: AppColors.saffronPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final upNext =
        widget.relatedVlogs.where((v) => v.id != _currentVlog.id).toList();

    if (_isFullscreen) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              InAppReelPlayer(
                key: ValueKey('fs-${_currentVlog.id}'),
                videoUrl: _currentVlog.youtubeUrl,
                photoUrl: _currentVlog.thumbnailUrl,
                isActive: true,
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.fullscreen_exit_rounded),
                  onPressed: () => setState(() => _isFullscreen = false),
                  tooltip: 'Exit Fullscreen',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.pureWhite,
      body: SafeArea(
        child: Column(
          children: [
            // Pinned 16:9 YouTube-style Video Player
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    InAppReelPlayer(
                      key: ValueKey(_currentVlog.id),
                      videoUrl: _currentVlog.youtubeUrl,
                      photoUrl: _currentVlog.thumbnailUrl,
                      isActive: true,
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black45,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Minimize',
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black45,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.fullscreen_rounded),
                        onPressed: () => setState(() => _isFullscreen = true),
                        tooltip: 'Fullscreen',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Scrollable Video Details + Action Bar + Up Next
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _currentVlog.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.darkSlate,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_currentVlog.viewsLabel} • ${_currentVlog.publishedAgo} • ${_currentVlog.destinationName}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.subtleGrey,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Creator Row
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AppColors.saffronPrimary,
                              child: Text(
                                _currentVlog.creatorAvatarInitial,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _currentVlog.creatorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: AppColors.darkSlate,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.peacockTeal.withAlpha(24),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                _currentVlog.destinationName,
                                style: const TextStyle(
                                  color: AppColors.peacockTeal,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // YouTube-style Action Chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildActionChip(
                                icon: _isLiked
                                    ? Icons.thumb_up_rounded
                                    : Icons.thumb_up_outlined,
                                label: _isLiked ? 'Liked' : 'Like',
                                isActive: _isLiked,
                                onTap: () =>
                                    setState(() => _isLiked = !_isLiked),
                              ),
                              const SizedBox(width: 10),
                              _buildActionChip(
                                icon: Icons.share_rounded,
                                label: 'Share',
                                onTap: _shareVlog,
                              ),
                              const SizedBox(width: 10),
                              _buildActionChip(
                                icon: _isSaved
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                label: _isSaved ? 'Saved' : 'Save',
                                isActive: _isSaved,
                                onTap: () =>
                                    setState(() => _isSaved = !_isSaved),
                              ),
                              const SizedBox(width: 10),
                              _buildActionChip(
                                icon: Icons.fullscreen_rounded,
                                label: 'Fullscreen',
                                onTap: () =>
                                    setState(() => _isFullscreen = true),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Expandable Description Box
                        GestureDetector(
                          onTap: () => setState(() =>
                              _isDescriptionExpanded = !_isDescriptionExpanded),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.templeStoneSurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.stoneBorder),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _currentVlog.description,
                                  maxLines: _isDescriptionExpanded ? null : 2,
                                  overflow: _isDescriptionExpanded
                                      ? TextOverflow.visible
                                      : TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.darkSlate,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _isDescriptionExpanded
                                      ? 'Show less'
                                      : '...more',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.saffronPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Up Next Section
                  if (upNext.isNotEmpty) ...[
                    const Divider(height: 24, color: AppColors.stoneBorder),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
                      child: Text(
                        'Up Next',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkSlate,
                        ),
                      ),
                    ),
                    ...upNext.map(
                      (vlog) => InkWell(
                        onTap: () => _selectVlog(vlog),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: SizedBox(
                                  width: 140,
                                  height: 80,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      Image.network(
                                        vlog.thumbnailUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) =>
                                            Container(color: AppColors.darkSlate),
                                      ),
                                      Positioned(
                                        right: 6,
                                        bottom: 6,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 5, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.black87,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            vlog.duration,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vlog.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                        color: AppColors.darkSlate,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${vlog.creatorName} • ${vlog.viewsLabel}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.subtleGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.saffronPrimary.withAlpha(24)
              : AppColors.templeStoneSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive ? AppColors.saffronPrimary : AppColors.stoneBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: isActive ? AppColors.saffronPrimary : AppColors.darkSlate,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isActive ? AppColors.saffronPrimary : AppColors.darkSlate,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
