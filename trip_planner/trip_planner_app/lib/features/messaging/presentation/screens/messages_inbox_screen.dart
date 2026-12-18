import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../social/presentation/screens/account_search_screen.dart';
import '../../domain/models/chat_models.dart';
import '../controllers/messaging_controller.dart';
import 'chat_detail_screen.dart';

/// Instagram-style Direct Messages inbox for Bharat Yatra.
class MessagesInboxScreen extends ConsumerStatefulWidget {
  const MessagesInboxScreen({super.key});

  @override
  ConsumerState<MessagesInboxScreen> createState() =>
      _MessagesInboxScreenState();
}

class _MessagesInboxScreenState extends ConsumerState<MessagesInboxScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  Future<void> _showNewChatDialog() async {
    final createdName = await showDialog<String>(
      context: context,
      builder: (_) => const _NewChatDialog(),
    );

    if (createdName != null && mounted) {
      final threadId =
          ref.read(messagingControllerProvider.notifier).createThread(createdName);
      _openThread(threadId);
    }
  }

  void _openThread(String threadId) {
    ref.read(messagingControllerProvider.notifier).markThreadRead(threadId);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatDetailScreen(threadId: threadId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(messagingControllerProvider);
    final threads = state.filteredThreads;
    final activeThreads = state.threads.where((t) => t.isOnline).toList();

    return ColoredBox(
      color: AppColors.pureWhite,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            backgroundColor: AppColors.pureWhite,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 16,
            title: const Text(
              'Messages',
              style: TextStyle(
                color: AppColors.darkSlate,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Discover Accounts',
                icon: const Icon(
                  Icons.person_search_rounded,
                  color: AppColors.darkSlate,
                  size: 22,
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AccountSearchScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'New Message',
                icon: const Icon(
                  Icons.edit_square,
                  color: AppColors.darkSlate,
                  size: 22,
                ),
                onPressed: _showNewChatDialog,
              ),
              const SizedBox(width: 6),
            ],
          ),

          // Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) =>
                    ref.read(messagingControllerProvider.notifier).setSearchQuery(v),
                decoration: InputDecoration(
                  hintText: 'Search messages or yatris...',
                  hintStyle: const TextStyle(
                    color: AppColors.subtleGrey,
                    fontSize: 13.5,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.subtleGrey,
                    size: 20,
                  ),
                  filled: true,
                  fillColor: AppColors.templeStoneSurface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),

          // Active Yatris Horizontal Strip
          if (activeThreads.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: activeThreads.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final t = activeThreads[index];
                    return GestureDetector(
                      onTap: () => _openThread(t.id),
                      child: SizedBox(
                        width: 64,
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor:
                                      AppColors.saffronPrimary.withAlpha(30),
                                  child: Text(
                                    t.avatarInitial,
                                    style: const TextStyle(
                                      color: AppColors.saffronPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 1,
                                  bottom: 1,
                                  child: Container(
                                    width: 13,
                                    height: 13,
                                    decoration: BoxDecoration(
                                      color: AppColors.satvikGreen,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              t.participantName.split(' ').first,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.darkSlate,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          // Threads List
          if (threads.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'No conversations found',
                  style: TextStyle(color: AppColors.subtleGrey),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(bottom: 108),
              sliver: SliverList.builder(
                itemCount: threads.length,
                itemBuilder: (context, index) {
                  final thread = threads[index];
                  return _buildThreadTile(thread);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildThreadTile(ChatThread thread) {
    final last = thread.lastMessage;
    final hasUnread = thread.unreadCount > 0;

    return InkWell(
      onTap: () => _openThread(thread.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.saffronPrimary.withAlpha(28),
                  child: Text(
                    thread.avatarInitial,
                    style: const TextStyle(
                      color: AppColors.saffronPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                if (thread.isOnline)
                  Positioned(
                    right: 1,
                    bottom: 1,
                    child: Container(
                      width: 13,
                      height: 13,
                      decoration: BoxDecoration(
                        color: AppColors.satvikGreen,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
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
                          thread.participantName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight:
                                hasUnread ? FontWeight.bold : FontWeight.w600,
                            color: AppColors.darkSlate,
                          ),
                        ),
                      ),
                      if (thread.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: AppColors.peacockTeal,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          last == null
                              ? 'Tap to start chatting'
                              : '${last.isMe ? "You: " : ""}${last.text}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: hasUnread
                                ? AppColors.darkSlate
                                : AppColors.subtleGrey,
                            fontWeight:
                                hasUnread ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (last != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          '• ${_formatTime(last.timestamp)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.subtleGrey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (hasUnread) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.saffronPrimary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${thread.unreadCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NewChatDialog extends StatefulWidget {
  const _NewChatDialog();

  @override
  State<_NewChatDialog> createState() => _NewChatDialogState();
}

class _NewChatDialogState extends State<_NewChatDialog> {
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Message'),
      content: TextField(
        controller: _nameCtrl,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: 'Enter yatri or guide name...',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _nameCtrl.text.trim();
            if (text.isNotEmpty) {
              Navigator.pop(context, text);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.saffronPrimary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Chat'),
        ),
      ],
    );
  }
}
