import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/services/social_features_service.dart';

/// Instagram-style Activity & Notifications Feed screen.
class ActivityNotificationsScreen extends StatefulWidget {
  const ActivityNotificationsScreen({super.key});

  @override
  State<ActivityNotificationsScreen> createState() =>
      _ActivityNotificationsScreenState();
}

class _ActivityNotificationsScreenState
    extends State<ActivityNotificationsScreen> {
  List<YatraNotificationItem> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await SocialFeaturesService.fetchNotifications();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
    SocialFeaturesService.markAllNotificationsRead();
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'follow':
        return Icons.person_add_rounded;
      case 'comment':
        return Icons.chat_bubble_rounded;
      case 'dm':
        return Icons.mark_chat_unread_rounded;
      case 'upload':
        return Icons.play_circle_filled_rounded;
      default:
        return Icons.favorite_rounded;
    }
  }

  Color _colorFor(String type) {
    switch (type) {
      case 'follow':
        return AppColors.peacockTeal;
      case 'dm':
        return AppColors.saffronPrimary;
      case 'upload':
        return AppColors.marigoldSecondary;
      default:
        return AppColors.errorRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: AppBar(
        title: const Text(
          'Activity & Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(
                  child: Text(
                    'No notifications yet.\nLikes, followers, comments & DMs appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.subtleGrey),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final n = _items[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: n.isRead
                              ? AppColors.pureWhite
                              : AppColors.saffronPrimary.withAlpha(14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.stoneBorder),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _colorFor(n.type).withAlpha(26),
                            child: Icon(_iconFor(n.type),
                                color: _colorFor(n.type), size: 20),
                          ),
                          title: Text(
                            '${n.actorName} • ${n.title}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: n.body?.isNotEmpty == true
                              ? Text(
                                  n.body!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                )
                              : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
