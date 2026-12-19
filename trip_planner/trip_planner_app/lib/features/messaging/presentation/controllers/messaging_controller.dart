import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/presentation/controllers/auth_controller.dart';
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
  RealtimeChannel? _dmChannel;
  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  MessagingState build() {
    // Rebuild & clear cached threads/realtime channel whenever the signed-in user changes.
    ref.watch(currentUserProvider.select((u) => u?.id));

    ref.onDispose(() {
      _dmChannel?.unsubscribe();
      _dmChannel = null;
    });

    final now = DateTime.now();
    final initial = MessagingState(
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

    Future.microtask(_loadAndSubscribeRemoteDms);
    return initial;
  }

  Future<void> _loadAndSubscribeRemoteDms() async {
    final supabase = _client;
    final currentUserId = supabase?.auth.currentUser?.id;
    if (supabase == null || currentUserId == null) return;

    try {
      final rows = await supabase
          .from('yatra_direct_messages')
          .select()
          .or('sender_id.eq.$currentUserId,recipient_id.eq.$currentUserId')
          .order('created_at', ascending: true);

      final grouped = <String, List<ChatMessage>>{};
      final peerIds = <String>{};

      for (final raw in (rows as List)) {
        final row = Map<String, dynamic>.from(raw as Map);
        final senderId = row['sender_id'] as String;
        final recipientId = row['recipient_id'] as String;
        final peerId = senderId == currentUserId ? recipientId : senderId;
        peerIds.add(peerId);

        grouped.putIfAbsent(peerId, () => []).add(
              ChatMessage(
                id: row['id'] as String,
                senderId: senderId == currentUserId ? 'me' : 'other',
                text: row['text'] as String? ?? '',
                timestamp: DateTime.tryParse(row['created_at'] as String? ?? '') ??
                    DateTime.now(),
                isRead: (row['is_read'] as bool?) ?? true,
                reaction: row['reaction'] as String?,
                replyToText: row['reply_to_text'] as String?,
                sharedStoryId: row['shared_story_id'] as String?,
                sharedTitle: row['shared_title'] as String?,
                sharedMediaUrl: row['shared_media_url'] as String?,
              ),
            );
      }

      if (peerIds.isNotEmpty) {
        final profiles = await supabase
            .from('profiles')
            .select('id, username, full_name, email')
            .inFilter('id', peerIds.toList());

        final profileMap = <String, Map<String, dynamic>>{};
        for (final p in (profiles as List)) {
          final m = Map<String, dynamic>.from(p as Map);
          profileMap[m['id'] as String] = m;
        }

        final remoteThreads = <ChatThread>[];
        for (final entry in grouped.entries) {
          final peerId = entry.key;
          final p = profileMap[peerId];
          final fullName = (p?['full_name'] as String?)?.trim();
          final email = (p?['email'] as String?)?.trim();
          final username = (p?['username'] as String?)?.trim();
          final name = (fullName != null && fullName.isNotEmpty)
              ? fullName
              : (username != null && username.isNotEmpty
                  ? username
                  : (email?.split('@').first ?? 'Yatri'));
          final handle = username != null && username.isNotEmpty
              ? '@$username'
              : '@${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
          final unread = entry.value.where((m) => !m.isMe && !m.isRead).length;

          remoteThreads.add(
            ChatThread(
              id: 'dm-$peerId',
              recipientUserId: peerId,
              participantName: name,
              participantHandle: handle,
              avatarInitial: name.isNotEmpty ? name[0].toUpperCase() : 'Y',
              isVerified: true,
              isOnline: true,
              unreadCount: unread,
              messages: entry.value,
            ),
          );
        }

        remoteThreads.sort((a, b) {
          final at = a.lastMessage?.timestamp ?? DateTime(2000);
          final bt = b.lastMessage?.timestamp ?? DateTime(2000);
          return bt.compareTo(at);
        });

        final existingIds = remoteThreads.map((t) => t.id).toSet();
        final merged = [
          ...remoteThreads,
          ...state.threads.where((t) => !existingIds.contains(t.id)),
        ];
        state = state.copyWith(threads: merged);
      }

      _dmChannel?.unsubscribe();
      _dmChannel = supabase
          .channel('yatra_dms_$currentUserId')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'yatra_direct_messages',
            callback: (payload) => _handleRealtimeInsert(payload.newRecord),
          )
          .subscribe();
    } catch (e) {
      debugPrint('MessagingController remote DM load error: $e');
    }
  }

  Future<void> _handleRealtimeInsert(Map<String, dynamic> row) async {
    final supabase = _client;
    final currentUserId = supabase?.auth.currentUser?.id;
    if (currentUserId == null) return;

    final senderId = row['sender_id'] as String?;
    final recipientId = row['recipient_id'] as String?;
    if (senderId != currentUserId && recipientId != currentUserId) return;

    final peerId = senderId == currentUserId ? recipientId! : senderId!;
    final threadId = 'dm-$peerId';
    final msgId = row['id'] as String;

    final alreadyHas = state.threads.any(
      (t) => t.id == threadId && t.messages.any((m) => m.id == msgId),
    );
    if (alreadyHas) return;

    final newMsg = ChatMessage(
      id: msgId,
      senderId: senderId == currentUserId ? 'me' : 'other',
      text: row['text'] as String? ?? '',
      timestamp: DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
      isRead: (row['is_read'] as bool?) ?? false,
      reaction: row['reaction'] as String?,
      replyToText: row['reply_to_text'] as String?,
      sharedStoryId: row['shared_story_id'] as String?,
      sharedTitle: row['shared_title'] as String?,
      sharedMediaUrl: row['shared_media_url'] as String?,
    );

    final exists = state.threads.any((t) => t.id == threadId);
    if (!exists) {
      await _loadAndSubscribeRemoteDms();
      return;
    }

    final updated = state.threads.map((t) {
      if (t.id == threadId) {
        return t.copyWith(
          unreadCount: newMsg.isMe ? t.unreadCount : t.unreadCount + 1,
          messages: [...t.messages, newMsg],
        );
      }
      return t;
    }).toList();

    updated.sort((a, b) {
      if (a.id == threadId) return -1;
      if (b.id == threadId) return 1;
      return 0;
    });
    state = state.copyWith(threads: updated);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void markThreadRead(String threadId) {
    ChatThread? target;
    state = state.copyWith(
      threads: state.threads.map((t) {
        if (t.id == threadId) {
          target = t;
          if (t.unreadCount > 0) {
            return t.copyWith(unreadCount: 0);
          }
        }
        return t;
      }).toList(),
    );

    final supabase = _client;
    final currentUserId = supabase?.auth.currentUser?.id;
    final peerId = target?.recipientUserId;
    if (supabase != null && currentUserId != null && peerId != null) {
      supabase
          .from('yatra_direct_messages')
          .update({'is_read': true})
          .eq('sender_id', peerId)
          .eq('recipient_id', currentUserId)
          .then((_) {})
          .catchError((_) {});
    }
  }

  void sendMessage(
    String threadId,
    String text, {
    String? replyToText,
    String? sharedStoryId,
    String? sharedTitle,
    String? sharedMediaUrl,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final tempId = 'msg-${DateTime.now().millisecondsSinceEpoch}';
    final msg = ChatMessage(
      id: tempId,
      senderId: 'me',
      text: trimmed,
      timestamp: DateTime.now(),
      replyToText: replyToText,
      sharedStoryId: sharedStoryId,
      sharedTitle: sharedTitle,
      sharedMediaUrl: sharedMediaUrl,
    );

    ChatThread? targetThread;
    final updated = state.threads.map((t) {
      if (t.id == threadId) {
        targetThread = t;
        return t.copyWith(
          unreadCount: 0,
          messages: [...t.messages, msg],
        );
      }
      return t;
    }).toList();

    updated.sort((a, b) {
      if (a.id == threadId) return -1;
      if (b.id == threadId) return 1;
      return 0;
    });

    state = state.copyWith(threads: updated);

    final supabase = _client;
    final currentUserId = supabase?.auth.currentUser?.id;
    final recipientId = targetThread?.recipientUserId;
    if (supabase != null && currentUserId != null && recipientId != null) {
      supabase
          .from('yatra_direct_messages')
          .insert({
            'sender_id': currentUserId,
            'recipient_id': recipientId,
            'text': trimmed,
            if (replyToText != null) 'reply_to_text': replyToText,
            if (sharedStoryId != null && _uuidRegex.hasMatch(sharedStoryId))
              'shared_story_id': sharedStoryId,
            if (sharedTitle != null) 'shared_title': sharedTitle,
            if (sharedMediaUrl != null) 'shared_media_url': sharedMediaUrl,
          })
          .select()
          .single()
          .then((inserted) {
        final realId = inserted['id'] as String?;
        if (realId != null) {
          state = state.copyWith(
            threads: state.threads.map((t) {
              if (t.id != threadId) return t;
              return t.copyWith(
                messages: t.messages
                    .map((m) => m.id == tempId ? m.copyWith(id: realId) : m)
                    .toList(),
              );
            }).toList(),
          );
        }
        return supabase.from('yatra_notifications').insert({
          'user_id': recipientId,
          'actor_id': currentUserId,
          'actor_name':
              supabase.auth.currentUser?.userMetadata?['full_name'] ?? 'Yatri',
          'type': 'dm',
          'title': 'New Direct Message',
          'body': trimmed,
          'target_id': currentUserId,
        });
      }).catchError((Object e) {
        debugPrint('Persist DM failed: $e');
      });
    }
  }

  void reactToMessage(String threadId, String messageId, String emoji) {
    String? nextReaction;
    state = state.copyWith(
      threads: state.threads.map((t) {
        if (t.id != threadId) return t;
        return t.copyWith(
          messages: t.messages.map((m) {
            if (m.id != messageId) return m;
            nextReaction = m.reaction == emoji ? '' : emoji;
            return m.copyWith(reaction: nextReaction);
          }).toList(),
        );
      }).toList(),
    );

    final supabase = _client;
    if (supabase != null &&
        _uuidRegex.hasMatch(messageId) &&
        nextReaction != null) {
      supabase
          .from('yatra_direct_messages')
          .update({'reaction': nextReaction})
          .eq('id', messageId)
          .then((_) {})
          .catchError((_) {});
    }
  }

  String createThread(
    String participantName, {
    String? recipientUserId,
    String? handle,
  }) {
    if (recipientUserId != null && recipientUserId.isNotEmpty) {
      final dmId = 'dm-$recipientUserId';
      final existing = state.threads.where((t) => t.id == dmId);
      if (existing.isNotEmpty) return existing.first.id;

      final clean = participantName.trim();
      final resolvedHandle = handle ??
          '@${clean.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
      final newThread = ChatThread(
        id: dmId,
        recipientUserId: recipientUserId,
        participantName: clean,
        participantHandle: resolvedHandle,
        avatarInitial: clean.isNotEmpty ? clean[0].toUpperCase() : 'Y',
        isVerified: true,
        isOnline: true,
        messages: const [],
      );
      state = state.copyWith(threads: [newThread, ...state.threads]);
      return dmId;
    }

    final clean = participantName.trim();
    final id = 'thread-${DateTime.now().millisecondsSinceEpoch}';
    final resolvedHandle = handle ??
        '@${clean.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final newThread = ChatThread(
      id: id,
      participantName: clean,
      participantHandle: resolvedHandle,
      avatarInitial: clean.isNotEmpty ? clean[0].toUpperCase() : 'Y',
      isOnline: true,
      messages: const [],
    );
    state = state.copyWith(threads: [newThread, ...state.threads]);
    return id;
  }

  Future<void> refreshRemoteThreads() => _loadAndSubscribeRemoteDms();
}
