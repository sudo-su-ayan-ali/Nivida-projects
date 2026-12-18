import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../social/data/services/social_profile_service.dart';
import '../controllers/messaging_controller.dart';

/// Bottom sheet to share any Reel, Vlog, or Story directly to a DM thread or account.
class ShareToDmSheet extends ConsumerStatefulWidget {
  final String title;
  final String? storyId;
  final String? mediaUrl;

  const ShareToDmSheet({
    super.key,
    required this.title,
    this.storyId,
    this.mediaUrl,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    String? storyId,
    String? mediaUrl,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ShareToDmSheet(
        title: title,
        storyId: storyId,
        mediaUrl: mediaUrl,
      ),
    );
  }

  @override
  ConsumerState<ShareToDmSheet> createState() => _ShareToDmSheetState();
}

class _ShareToDmSheetState extends ConsumerState<ShareToDmSheet> {
  final _searchCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  List<PublicCreatorProfile> _accounts = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    setState(() => _searching = true);
    final res = await SocialProfileService.searchAccounts(q);
    if (!mounted) return;
    setState(() {
      _accounts = res;
      _searching = false;
    });
  }

  void _sendToThread(String threadId, String recipientName) {
    final note = _noteCtrl.text.trim();
    final msgText = note.isNotEmpty
        ? '$note\n🎬 Shared: ${widget.title}'
        : '🎬 Shared: ${widget.title}';
    ref.read(messagingControllerProvider.notifier).sendMessage(
          threadId,
          msgText,
          sharedStoryId: widget.storyId,
          sharedTitle: widget.title,
          sharedMediaUrl: widget.mediaUrl,
        );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Sent to $recipientName in DMs!'),
        backgroundColor: AppColors.saffronPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final threads = ref.watch(messagingControllerProvider).threads;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.65,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.stoneBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                'Share to Direct Message',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkSlate,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  hintText: 'Write a message (optional)...',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchCtrl,
                onChanged: _search,
                decoration: const InputDecoration(
                  hintText: 'Search @username or name...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  children: [
                    if (threads.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Recent Chats',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.subtleGrey,
                          ),
                        ),
                      ),
                      ...threads.map((t) => ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.saffronPrimary.withAlpha(28),
                              child: Text(
                                t.avatarInitial,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.saffronPrimary,
                                ),
                              ),
                            ),
                            title: Text(t.participantName),
                            subtitle: Text(t.participantHandle),
                            trailing: ElevatedButton(
                              onPressed: () =>
                                  _sendToThread(t.id, t.participantName),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(64, 34),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                              ),
                              child: const Text('Send'),
                            ),
                          )),
                    ],
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        'Accounts',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.subtleGrey,
                        ),
                      ),
                    ),
                    if (_searching)
                      const Center(child: CircularProgressIndicator())
                    else
                      ..._accounts.map((acc) => ListTile(
                            dense: true,
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.peacockTeal.withAlpha(25),
                              child: Text(
                                acc.fullName[0].toUpperCase(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.peacockTeal,
                                ),
                              ),
                            ),
                            title: Text(acc.fullName),
                            subtitle: Text(acc.handle),
                            trailing: OutlinedButton(
                              onPressed: () {
                                final threadId = ref
                                    .read(messagingControllerProvider.notifier)
                                    .createThread(
                                      acc.fullName,
                                      recipientUserId: acc.id,
                                      handle: acc.handle,
                                    );
                                _sendToThread(threadId, acc.fullName);
                              },
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(64, 34),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                              ),
                              child: const Text('Send'),
                            ),
                          )),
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
