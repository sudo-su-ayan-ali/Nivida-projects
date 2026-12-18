import 'package:flutter/foundation.dart';
import 'recommended_place.dart';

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
  final List<RecommendedPlace>? recommendedPlaces;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.generatedItinerary,
    this.suggestedReplies,
    this.recommendedPlaces,
  });

  ChatMessage copyWith({
    String? id,
    String? text,
    MessageSender? sender,
    DateTime? timestamp,
    Map<String, dynamic>? generatedItinerary,
    List<String>? suggestedReplies,
    List<RecommendedPlace>? recommendedPlaces,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      sender: sender ?? this.sender,
      timestamp: timestamp ?? this.timestamp,
      generatedItinerary: generatedItinerary ?? this.generatedItinerary,
      suggestedReplies: suggestedReplies ?? this.suggestedReplies,
      recommendedPlaces: recommendedPlaces ?? this.recommendedPlaces,
    );
  }
}
