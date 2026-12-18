import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/chat_models.dart';

class MessagingState {
  final List<ChatThread> threads;
  final String searchQuery;

  const MessagingState({
    required this.threads,
    this.searchQuery = '',
  });

  int get totalUnread =>
      threads.fold<int>(0, (sum, t) => sum + t.unreadCount);

  List<ChatThread> get filteredThreads {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return threads;
    return threads.where((t) {
      return t.participantName.toLowerCase().contains(q) ||
          t.participantHandle.toLowerCase().contains(q) ||
          (t.lastMessage?.text.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  MessagingState copyWith({
    List<ChatThread>? threads,
    String? searchQuery,
  }) {
    return MessagingState(
      threads: threads ?? this.threads,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

final messagingControllerProvider =
    NotifierProvider<MessagingController, MessagingState>(
  MessagingController.new,
);

class MessagingController extends Notifier<MessagingState> {
  @override
  MessagingState build() {
    final now = DateTime.now();
    return MessagingState(
      threads: [
        ChatThread(
          id: 'thread-ambaji',
          participantName: 'Ambaji Yatra Group',
          participantHandle: '@ambaji_yatris',
          avatarInitial: 'A',
          isVerified: true,
          isOnline: true,
          unreadCount: 2,
          messages: [
            ChatMessage(
              id: 'm1',
              senderId: 'other',
              text: 'Jai Ambe! Mangla Aarti starts at 7:00 AM tomorrow.',
              timestamp: now.subtract(const Duration(minutes: 25)),
            ),
            ChatMessage(
              id: 'm2',
              senderId: 'other',
              text: 'Are we meeting near Gabbar ropeway gate at 6:30?',
              timestamp: now.subtract(const Duration(minutes: 12)),
            ),
          ],
        ),
        ChatThread(
          id: 'thread-abu',
          participantName: 'Mount Abu Local Guide',
          participantHandle: '@abu_heritage',
          avatarInitial: 'M',
          isVerified: true,
          isOnline: true,
          unreadCount: 0,
          messages: [
            ChatMessage(
              id: 'm3',
              senderId: 'me',
              text: 'Hi! What is the best time to visit Dilwara Temples?',
              timestamp: now.subtract(const Duration(hours: 3)),
            ),
            ChatMessage(
              id: 'm4',
              senderId: 'other',
              text: '12:00 PM to 3:00 PM is ideal—less crowd and clear light.',
              timestamp: now.subtract(const Duration(hours: 2, minutes: 45)),
              reaction: '🙏',
            ),
          ],
        ),
        ChatThread(
          id: 'thread-varanasi',
          participantName: 'Ganga Aarti Host',
          participantHandle: '@kashi_ghats',
          avatarInitial: 'G',
          isVerified: false,
          isOnline: false,
          unreadCount: 1,
          messages: [
            ChatMessage(
              id: 'm5',
              senderId: 'other',
              text: 'Evening boat booking confirmed for Dashashwamedh Ghat!',
              timestamp: now.subtract(const Duration(days: 1)),
            ),
          ],
        ),
      ],
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void markThreadRead(String threadId) {
    state = state.copyWith(
      threads: state.threads.map((t) {
        if (t.id == threadId && t.unreadCount > 0) {
          return t.copyWith(unreadCount: 0);
        }
        return t;
      }).toList(),
    );
  }

  void sendMessage(
    String threadId,
    String text, {
    String? replyToText,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final msg = ChatMessage(
      id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
      senderId: 'me',
      text: trimmed,
      timestamp: DateTime.now(),
      replyToText: replyToText,
    );

    final updated = state.threads.map((t) {
      if (t.id == threadId) {
        return t.copyWith(
          unreadCount: 0,
          messages: [...t.messages, msg],
        );
      }
      return t;
    }).toList();

    // Move active thread to top like Instagram DMs
    updated.sort((a, b) {
      if (a.id == threadId) return -1;
      if (b.id == threadId) return 1;
      return 0;
    });

    state = state.copyWith(threads: updated);
  }

  void reactToMessage(String threadId, String messageId, String emoji) {
    state = state.copyWith(
      threads: state.threads.map((t) {
        if (t.id != threadId) return t;
        return t.copyWith(
          messages: t.messages.map((m) {
            if (m.id != messageId) return m;
            return m.copyWith(reaction: m.reaction == emoji ? '' : emoji);
          }).toList(),
        );
      }).toList(),
    );
  }

  String createThread(String participantName) {
    final clean = participantName.trim();
    final id = 'thread-${DateTime.now().millisecondsSinceEpoch}';
    final handle = '@${clean.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final newThread = ChatThread(
      id: id,
      participantName: clean,
      participantHandle: handle,
      avatarInitial: clean.isNotEmpty ? clean[0].toUpperCase() : 'Y',
      isOnline: true,
      messages: const [],
    );
    state = state.copyWith(threads: [newThread, ...state.threads]);
    return id;
  }
}
