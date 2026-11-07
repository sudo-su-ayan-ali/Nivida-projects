import '../../domain/models/chat_message.dart';
import '../../domain/models/aarti_schedule_model.dart';
import '../../domain/models/accessibility_profile.dart';
import '../../domain/models/emergency_beacon.dart';
import '../../domain/repositories/innovations_repository.dart';

class InnovationsRepositoryImpl implements InnovationsRepository {
  final List<AartiScheduleItem> _aartiSchedules = [
    // Ambaji Temple (Shaktipeeth)
    const AartiScheduleItem(
      templeId: 'attr-ambaji-temple',
      templeName: 'Ambaji Mata Temple (Main Shrine)',
      operatingTown: 'ambaji',
      ritualType: RitualType.manglaAarti,
      hour: 7,
      minute: 30,
      durationMinutes: 45,
    ),
    const AartiScheduleItem(
      templeId: 'attr-ambaji-temple',
      templeName: 'Ambaji Mata Temple (Main Shrine)',
      operatingTown: 'ambaji',
      ritualType: RitualType.rajbhog,
      hour: 11,
      minute: 30,
      isDoorsClosed: true,
      durationMinutes: 60,
    ),
    const AartiScheduleItem(
      templeId: 'attr-ambaji-temple',
      templeName: 'Ambaji Mata Temple (Main Shrine)',
      operatingTown: 'ambaji',
      ritualType: RitualType.sandhyaAarti,
      hour: 19,
      minute: 0,
      durationMinutes: 45,
    ),
    const AartiScheduleItem(
      templeId: 'attr-ambaji-temple',
      templeName: 'Ambaji Mata Temple (Main Shrine)',
      operatingTown: 'ambaji',
      ritualType: RitualType.shayanAarti,
      hour: 21,
      minute: 0,
      durationMinutes: 30,
    ),

    // Arbuda Devi Temple (Mount Abu)
    const AartiScheduleItem(
      templeId: 'attr-arbuda-devi',
      templeName: 'Arbuda Devi (Adhar Devi) Cave Shrine',
      operatingTown: 'mount_abu',
      ritualType: RitualType.manglaAarti,
      hour: 6,
      minute: 30,
      durationMinutes: 30,
    ),
    const AartiScheduleItem(
      templeId: 'attr-arbuda-devi',
      templeName: 'Arbuda Devi (Adhar Devi) Cave Shrine',
      operatingTown: 'mount_abu',
      ritualType: RitualType.sandhyaAarti,
      hour: 18,
      minute: 30,
      durationMinutes: 45,
    ),

    // Dilwara Jain Temples (Mount Abu)
    const AartiScheduleItem(
      templeId: 'attr-dilwara-temples',
      templeName: 'Dilwara Sacred Jain Marble Shrines',
      operatingTown: 'mount_abu',
      ritualType: RitualType.shringarAarti,
      hour: 12,
      minute: 0,
      durationMinutes: 300, // Darshan open for tourists 12:00 to 17:00
    ),
  ];

  final Map<String, AccessibilityProfile> _accessibilityProfiles = {
    'attr-gabbar-hill': const AccessibilityProfile(
      attractionId: 'attr-gabbar-hill',
      attractionName: 'Gabbar Hill & Akhand Jyot',
      totalStairs: 999,
      hasRopeway: true,
      ropewayDetails: 'Udan Khatola Cable Car (4 mins travel, ₹135 round-trip ticket)',
      hasDoliService: true,
      doliApprovedRate: 1200.0,
      hasWheelchairAccess: false,
      medicalStations: [
        'Base Station Primary Aid Post',
        'Mid-Hill Drinking Water & Stretcher Station (Step 450)',
        'Top Shrine Oxygen Refill Point',
      ],
      elderGuidanceNotes:
          'Mandatory recommendation for senior pilgrims and cardiac patients: Utilize the 4-minute Udan Khatola ropeway. Stone steps are steep and lack continuous handrails.',
    ),
    'attr-arbuda-devi': const AccessibilityProfile(
      attractionId: 'attr-arbuda-devi',
      attractionName: 'Arbuda Devi (Adhar Devi) Temple',
      totalStairs: 365,
      hasRopeway: false,
      hasDoliService: true,
      doliApprovedRate: 850.0,
      hasWheelchairAccess: false,
      medicalStations: [
        'Hill Base Rest Shed & First-Aid Kiosk',
        'Cave Entry Stretcher Assistance Post',
      ],
      elderGuidanceNotes:
          'Involves climbing 365 steps carved into rock followed by crawling into a low-roofed natural cave. Registered Doli carriers available at hill base.',
    ),
    'attr-dilwara-temples': const AccessibilityProfile(
      attractionId: 'attr-dilwara-temples',
      attractionName: 'Dilwara Jain Temples',
      totalStairs: 15,
      hasRopeway: false,
      hasDoliService: false,
      hasWheelchairAccess: true,
      medicalStations: ['Main Temple Trust Administrative Clinic'],
      elderGuidanceNotes:
          'Flat marble courtyards with minimal steps. Wheelchairs available free of charge at trust security gate upon request.',
    ),
  };

  @override
  List<AartiScheduleItem> getAartiSchedules() {
    return List.unmodifiable(_aartiSchedules);
  }

  @override
  AccessibilityProfile? getAccessibilityProfile(String attractionId) {
    return _accessibilityProfiles[attractionId];
  }

  @override
  EmergencyBeacon getEmergencyBeacon({double? lat, double? lng}) {
    // If user is closer to Mount Abu vs Ambaji
    final currentLat = lat ?? 24.5925;
    final isMountAbu = currentLat >= 24.50;

    if (isMountAbu) {
      return const EmergencyBeacon(
        latitude: 24.5925,
        longitude: 72.7156,
        nearestLandmark: 'Nakki Lake Police Control Kiosk & RTDC Tourist Chowki',
        reunionPoint: 'Mount Abu Municipal Clock Tower Gate, Mall Road',
        emergencyPoliceNumber: '112',
        emergencyHospitalNumber: '02974-238411', // Global Hospital Mount Abu
        prefilledSmsText:
            'EMERGENCY PILGRIM SOS (Mount Abu): I need immediate assistance. My coordinates: 24.5925, 72.7156. Nearest landmark: Nakki Lake Police Kiosk.',
      );
    } else {
      return const EmergencyBeacon(
        latitude: 24.3314,
        longitude: 72.8468,
        nearestLandmark: 'Shree Ambaji Temple Trust Gate 1 Security Complex',
        reunionPoint: 'Main Temple Chawk Clock Tower & Yatri Suvidha Kendra',
        emergencyPoliceNumber: '112',
        emergencyHospitalNumber: '02749-262134', // Ambaji Cottage Hospital
        prefilledSmsText:
            'EMERGENCY PILGRIM SOS (Ambaji): I need immediate assistance. My coordinates: 24.3314, 72.8468. Nearest landmark: Ambaji Temple Gate 1.',
      );
    }
  }

  @override
  Future<ChatMessage> sendYatraMitraMessage({
    required String prompt,
    required List<ChatMessage> history,
  }) async {
    // Simulate real-time contextual intelligence for pilgrim query
    await Future<void>.delayed(const Duration(milliseconds: 600));

    final lower = prompt.toLowerCase();
    final now = DateTime.now();

    if (lower.contains('elder') ||
        lower.contains('senior') ||
        lower.contains('mother') ||
        lower.contains('father') ||
        lower.contains('knee') ||
        lower.contains('wheelchair') ||
        lower.contains('doli')) {
      return ChatMessage(
        id: 'msg-${now.millisecondsSinceEpoch}',
        sender: MessageSender.ai,
        timestamp: now,
        text:
            '🙏 **Pranam! For Senior & Elderly Pilgrims:**\n\n'
            '1. **Gabbar Hill (Ambaji)**: We strictly advise against climbing the 999 stairs. Please use the **Udan Khatola Ropeway (Cable Car)** which takes only 4 minutes.\n'
            '2. **Doli & Palki**: Available at both Gabbar Hill (₹1,200 approved ceiling) and Arbuda Devi (₹850 approved ceiling).\n'
            '3. **Dilwara Temples (Mount Abu)**: 100% senior-accessible with flat marble walkways and free wheelchair checkouts at the entrance.',
        suggestedReplies: [
          'Generate senior-friendly 2-day plan',
          'Where are the medical aid posts?',
          'Book certified doli service',
        ],
      );
    }

    if (lower.contains('jain') || lower.contains('chauvihar') || lower.contains('satvik') || lower.contains('food') || lower.contains('sunset')) {
      return ChatMessage(
        id: 'msg-${now.millisecondsSinceEpoch}',
        sender: MessageSender.ai,
        timestamp: now,
        text:
            '🍲 **Satvik & Jain Pilgrimage Dining Rules:**\n\n'
            '• **Chauvihar Rules**: All pure Jain Bhojanalayas in Ambaji and Mount Abu stop serving meal service promptly before sunset (around 18:15 PM).\n'
            '• **Zero Root Vegetables**: Verified partner restaurants (e.g., *Arbuda Pure Bhojanalaya* and *Ambaji Trust Bhojanalaya*) guarantee zero onions, garlic, potatoes, or underground roots.\n'
            '• **Free/Subsidized Prasad**: Available at Shree Ambaji Temple Trust Bhojanalaya daily from 11:30 AM to 14:00 PM.',
        suggestedReplies: [
          'Find Chauvihar dining near me',
          'View today’s sunset time',
          'Plan meals around Aarti times',
        ],
      );
    }

    if (lower.contains('aarti') || lower.contains('timing') || lower.contains('schedule') || lower.contains('kapat') || lower.contains('darshan')) {
      return ChatMessage(
        id: 'msg-${now.millisecondsSinceEpoch}',
        sender: MessageSender.ai,
        timestamp: now,
        text:
            '🔔 **Sacred Aarti & Darshan Timings Today:**\n\n'
            '• **Ambaji Mangla Aarti**: 07:30 AM\n'
            '• ⚠️ **Doors Closed for Rajbhog**: 11:30 AM – 12:30 PM *(No Darshan permitted)*\n'
            '• **Ambaji Sandhya Aarti**: 19:00 PM (Most auspicious evening lamp ceremony)\n'
            '• **Dilwara Tourist Darshan**: Strictly 12:00 PM – 17:00 PM only.',
        suggestedReplies: [
          'Set a reminder for Sandhya Aarti',
          'What is the dress code for Dilwara?',
          'Generate itinerary for evening aarti',
        ],
      );
    }

    if (lower.contains('plan') || lower.contains('generate') || lower.contains('itinerary')) {
      return ChatMessage(
        id: 'msg-${now.millisecondsSinceEpoch}',
        sender: MessageSender.ai,
        timestamp: now,
        text:
            '✨ **Sacred Pilgrimage Itinerary Generated:**\n\n'
            'I have crafted a 2-Day cross-border pilgrimage tailored with ropeway transfers, zero-ghat night driving, and guaranteed alignment with Ambaji evening Aarti.',
        generatedItinerary: {
          'title': 'Mount Abu & Ambaji Sugam Yatra (AI Mitra Tailored)',
          'days': 2,
          'elderOptimized': true,
          'dietary': 'jain_satvik',
          'totalEstimatedBudget': 6200,
        },
        suggestedReplies: [
          'Open in Full Itinerary View',
          'Add a taxi driver booking',
          'Customize timings',
        ],
      );
    }

    // Default friendly assistant response
    return ChatMessage(
      id: 'msg-${now.millisecondsSinceEpoch}',
      sender: MessageSender.ai,
      timestamp: now,
      text:
          '🙏 **Pranam! I am Yatra Mitra, your Sacred AI Pilgrimage Guide.**\n\n'
          'How can I help you have a peaceful and auspicious journey across Mount Abu and Ambaji today?\n\n'
          'You can ask me about:\n'
          '• Aarti & Darshan door-closing timings\n'
          '• Senior citizen doli/ropeway accessibility\n'
          '• Strict Jain (Chauvihar) dining options\n'
          '• Dress codes & sacred temple guidelines',
      suggestedReplies: [
        'Traveling with senior citizens',
        'Today\'s Aarti timings & Kapat status',
        'Strict Jain Chauvihar Bhojanalayas',
        'Generate custom 2-Day Yatra',
      ],
    );
  }
}
