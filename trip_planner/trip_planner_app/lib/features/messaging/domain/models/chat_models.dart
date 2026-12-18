class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final bool isRead;
  final String? reaction;
  final String? replyToText;
  final String? sharedStoryId;
  final String? sharedTitle;
  final String? sharedMediaUrl;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.timestamp,
    this.isRead = true,
    this.reaction,
    this.replyToText,
    this.sharedStoryId,
    this.sharedTitle,
    this.sharedMediaUrl,
  });

  bool get isMe => senderId == 'me';

  ChatMessage copyWith({
    String? id,
    String? reaction,
    bool? isRead,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      senderId: senderId,
      text: text,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      reaction: reaction ?? this.reaction,
      replyToText: replyToText,
      sharedStoryId: sharedStoryId,
      sharedTitle: sharedTitle,
      sharedMediaUrl: sharedMediaUrl,
    );
  }
}

class ChatThread {
  final String id;
  final String? recipientUserId;
  final String participantName;
  final String participantHandle;
  final String avatarInitial;
  final bool isVerified;
  final bool isOnline;
  final int unreadCount;
  final List<ChatMessage> messages;

  const ChatThread({
    required this.id,
    this.recipientUserId,
    required this.participantName,
    required this.participantHandle,
    required this.avatarInitial,
    this.isVerified = false,
    this.isOnline = false,
    this.unreadCount = 0,
    required this.messages,
  });

  ChatMessage? get lastMessage => messages.isNotEmpty ? messages.last : null;

  ChatThread copyWith({
    String? recipientUserId,
    int? unreadCount,
    List<ChatMessage>? messages,
  }) {
    return ChatThread(
      id: id,
      recipientUserId: recipientUserId ?? this.recipientUserId,
      participantName: participantName,
      participantHandle: participantHandle,
      avatarInitial: avatarInitial,
      isVerified: isVerified,
      isOnline: isOnline,
      unreadCount: unreadCount ?? this.unreadCount,
      messages: messages ?? this.messages,
    );
  }
}
