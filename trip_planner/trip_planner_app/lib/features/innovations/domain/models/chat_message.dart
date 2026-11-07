import 'package:flutter/foundation.dart';

enum MessageSender {
  user,
  ai,
  system,
}

@immutable
class ChatMessage {
  final String id;
  final String text;
  final MessageSender sender;
  final DateTime timestamp;
  final Map<String, dynamic>? generatedItinerary;
  final List<String>? suggestedReplies;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.generatedItinerary,
    this.suggestedReplies,
  });

  ChatMessage copyWith({
    String? id,
    String? text,
    MessageSender? sender,
    DateTime? timestamp,
    Map<String, dynamic>? generatedItinerary,
    List<String>? suggestedReplies,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      sender: sender ?? this.sender,
      timestamp: timestamp ?? this.timestamp,
      generatedItinerary: generatedItinerary ?? this.generatedItinerary,
      suggestedReplies: suggestedReplies ?? this.suggestedReplies,
    );
  }
}
