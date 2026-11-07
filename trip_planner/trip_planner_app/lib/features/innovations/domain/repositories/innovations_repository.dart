import '../models/chat_message.dart';
import '../models/aarti_schedule_model.dart';
import '../models/accessibility_profile.dart';
import '../models/emergency_beacon.dart';

abstract class InnovationsRepository {
  /// Send a natural-language query to Yatra Mitra AI and receive structured guidance or synthesized itinerary
  Future<ChatMessage> sendYatraMitraMessage({
    required String prompt,
    required List<ChatMessage> history,
  });

  /// Get live schedule of Aartis and Kapat (gate) door closings across Mount Abu and Ambaji
  List<AartiScheduleItem> getAartiSchedules();

  /// Retrieve accessibility profile (stairs, doli/palki rates, medical points) for a shrine
  AccessibilityProfile? getAccessibilityProfile(String attractionId);

  /// Get emergency SOS beacon details and nearest meeting point for a coordinate
  EmergencyBeacon getEmergencyBeacon({double? lat, double? lng});
}
