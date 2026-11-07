import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/aarti_schedule_model.dart';
import '../../domain/models/accessibility_profile.dart';
import '../../domain/models/emergency_beacon.dart';
import '../../domain/repositories/innovations_repository.dart';
import '../../data/repositories/innovations_repository_impl.dart';

final innovationsRepositoryProvider = Provider<InnovationsRepository>((ref) {
  return InnovationsRepositoryImpl();
});

class InnovationsState {
  final bool isChatLoading;
  final List<ChatMessage> chatMessages;
  final List<AartiScheduleItem> aartiSchedules;
  final String? activeFilterTown;
  final EmergencyBeacon? activeEmergencyBeacon;

  const InnovationsState({
    this.isChatLoading = false,
    this.chatMessages = const [],
    this.aartiSchedules = const [],
    this.activeFilterTown,
    this.activeEmergencyBeacon,
  });

  InnovationsState copyWith({
    bool? isChatLoading,
    List<ChatMessage>? chatMessages,
    List<AartiScheduleItem>? aartiSchedules,
    String? activeFilterTown,
    EmergencyBeacon? activeEmergencyBeacon,
  }) {
    return InnovationsState(
      isChatLoading: isChatLoading ?? this.isChatLoading,
      chatMessages: chatMessages ?? this.chatMessages,
      aartiSchedules: aartiSchedules ?? this.aartiSchedules,
      activeFilterTown: activeFilterTown ?? this.activeFilterTown,
      activeEmergencyBeacon: activeEmergencyBeacon ?? this.activeEmergencyBeacon,
    );
  }
}

class InnovationsController extends Notifier<InnovationsState> {
  late final InnovationsRepository _repository;

  @override
  InnovationsState build() {
    _repository = ref.read(innovationsRepositoryProvider);
    final schedules = _repository.getAartiSchedules();
    final beacon = _repository.getEmergencyBeacon();

    final welcomeMessage = ChatMessage(
      id: 'msg-welcome',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
      text:
          '🙏 **Pranam! I am Yatra Mitra, your Sacred AI Pilgrimage Companion.**\n\n'
          'I can help you plan your journey with sacred ritual precision, senior accessibility, and verified satvik food.\n\n'
          'What would you like to explore today?',
      suggestedReplies: [
        'Traveling with senior citizens',
        'Today\'s Aarti timings & Kapat status',
        'Strict Jain Chauvihar Bhojanalayas',
        'Generate custom 2-Day Yatra',
      ],
    );

    return InnovationsState(
      chatMessages: [welcomeMessage],
      aartiSchedules: schedules,
      activeEmergencyBeacon: beacon,
    );
  }

  Future<void> sendUserMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessage(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      text: text.trim(),
      sender: MessageSender.user,
      timestamp: DateTime.now(),
    );

    final updated = [...state.chatMessages, userMsg];
    state = state.copyWith(isChatLoading: true, chatMessages: updated);

    try {
      final aiReply = await _repository.sendYatraMitraMessage(
        prompt: text.trim(),
        history: updated,
      );

      state = state.copyWith(
        isChatLoading: false,
        chatMessages: [...state.chatMessages, aiReply],
      );
    } catch (e) {
      final errorMsg = ChatMessage(
        id: 'err-${DateTime.now().millisecondsSinceEpoch}',
        text: 'Sorry, I encountered an issue connecting to the pilgrimage knowledge base. Please try again.',
        sender: MessageSender.system,
        timestamp: DateTime.now(),
      );

      state = state.copyWith(
        isChatLoading: false,
        chatMessages: [...state.chatMessages, errorMsg],
      );
    }
  }

  void filterSchedulesByTown(String? town) {
    state = state.copyWith(activeFilterTown: town);
  }

  AccessibilityProfile? getAccessibilityForAttraction(String id) {
    return _repository.getAccessibilityProfile(id);
  }

  EmergencyBeacon refreshBeacon({double? lat, double? lng}) {
    final beacon = _repository.getEmergencyBeacon(lat: lat, lng: lng);
    state = state.copyWith(activeEmergencyBeacon: beacon);
    return beacon;
  }
}

final innovationsControllerProvider =
    NotifierProvider<InnovationsController, InnovationsState>(() {
  return InnovationsController();
});
