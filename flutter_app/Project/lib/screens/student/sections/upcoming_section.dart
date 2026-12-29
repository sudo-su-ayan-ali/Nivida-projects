import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/screens/student/widget/section_title.dart';
import 'package:shikshahub/screens/student/widget/upcoming_item.dart';
import 'package:shikshahub/services/platform_features_repository.dart';
import 'package:shikshahub/services/realtime_sync_service.dart';
import 'package:shikshahub/theme/app_theme.dart';

class UpcomingSection extends StatefulWidget {
  const UpcomingSection({super.key});

  @override
  State<UpcomingSection> createState() => _UpcomingSectionState();
}

class _UpcomingSectionState extends State<UpcomingSection> {
  List<Map<String, dynamic>> _remoteWorkshops = [];
  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    _loadRemoteWorkshops();
  }

  Future<void> _loadRemoteWorkshops() async {
    try {
      final rows = await PlatformFeaturesRepository().fetchLiveWorkshops();
      if (mounted) {
        setState(() => _remoteWorkshops = rows);
      }
    } catch (_) {
      // Fall back to local liveWorkshops list in offline/test mode.
    }
  }

  @override
  Widget build(BuildContext context) {
    final realtime = context.watch<RealtimeSyncService?>();
    if (realtime != null && realtime.revision != _lastSyncedRevision) {
      _lastSyncedRevision = realtime.revision;
      if (realtime.lastUpdatedTable == 'live_workshops') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadRemoteWorkshops();
        });
      }
    }

    final liveItems = <({String title, String subtitle, bool isLive})>[];
    final seenTitles = <String>{};

    for (final row in _remoteWorkshops) {
      final title = (row['title'] ?? '').toString();
      if (title.isEmpty || !seenTitles.add(title.toLowerCase())) continue;
      final desc = (row['description'] ?? '').toString();
      final meetingUrl = (row['meeting_url'] ?? '').toString();
      final isLive = meetingUrl.startsWith('live://') ||
          desc.toUpperCase().contains('LIVE NOW');
      liveItems.add((
        title: title,
        subtitle: desc.isNotEmpty ? desc : 'Live Workshop',
        isLive: isLive,
      ));
    }

    for (final w in liveWorkshops) {
      if (w.status != 'live' && w.status != 'upcoming') continue;
      if (!seenTitles.add(w.title.toLowerCase())) continue;
      liveItems.add((
        title: w.title,
        subtitle: '${w.scheduledOn} • ${w.duration}',
        isLive: w.status == 'live',
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle(
          title: 'Upcoming & Live Classes',
          subtitle: 'Live workshops and next learning activities',
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < liveItems.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                UpcomingItem(
                  title: liveItems[i].title,
                  date: liveItems[i].subtitle,
                  icon: Icons.video_camera_front,
                  backgroundColor: liveItems[i].isLive
                      ? AppTheme.rose.withAlpha(24)
                      : AppTheme.skyBg,
                  iconColor:
                      liveItems[i].isLive ? AppTheme.rose : AppTheme.skyFg,
                  isLive: liveItems[i].isLive,
                  onTap: () {
                    ScaffoldMessenger.of(context)
                      ..clearSnackBars()
                      ..showSnackBar(
                        SnackBar(
                          content: Text(
                            liveItems[i].isLive
                                ? 'Joining live class: ${liveItems[i].title}...'
                                : '${liveItems[i].title} is scheduled for ${liveItems[i].subtitle}.',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  },
                ),
              ],
              if (liveItems.isNotEmpty) const Divider(height: 1),
              const UpcomingItem(
                title: 'Chemistry Assignment',
                date: 'Friday · Due 11:59 PM',
                icon: Icons.assignment,
                backgroundColor: AppTheme.yellowBg,
                iconColor: AppTheme.yellowFg,
              ),
              const Divider(height: 1),
              const UpcomingItem(
                title: 'Mathematics Quiz',
                date: 'Saturday · 10:00 AM',
                icon: Icons.quiz,
                backgroundColor: AppTheme.mintBg,
                iconColor: AppTheme.mintFg,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
