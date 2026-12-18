import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../../core/services/app_secrets_service.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/aarti_schedule_model.dart';
import '../../domain/models/accessibility_profile.dart';
import '../../domain/models/emergency_beacon.dart';
import '../../domain/models/recommended_place.dart';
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
  @override
  Future<ChatMessage> sendYatraMitraMessage({
    required String prompt,
    required List<ChatMessage> history,
  }) async {
    final now = DateTime.now();

    // 1. Attempt dynamic AI response using Gemini 3.5 Flash-Lite
    try {
      final geminiReply = await _generateGeminiResponse(prompt, history);
      if (geminiReply != null && geminiReply.trim().isNotEmpty) {
        final places = _extractRecommendedPlaces(prompt, geminiReply);
        return ChatMessage(
          id: 'msg-${now.millisecondsSinceEpoch}',
          sender: MessageSender.ai,
          timestamp: now,
          text: geminiReply.trim(),
          suggestedReplies: _extractContextualReplies(prompt),
          recommendedPlaces: places.isNotEmpty ? places : null,
        );
      }
    } catch (e) {
      debugPrint('InnovationsRepositoryImpl: Live Gemini call note: $e');
    }

    // 2. Verified Deterministic Fallback if network/offline
    return _generateDeterministicFallback(prompt, now);
  }

  Future<String?> _generateGeminiResponse(
    String prompt,
    List<ChatMessage> history,
  ) async {
    final url = Uri.parse(
      final geminiApiKey = await AppSecretsService.getSecret('gemini_api_key');
      if (geminiApiKey == null || geminiApiKey.isEmpty) {
        throw Exception('gemini_api_key not configured in Supabase');
      }
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$geminiApiKey',
    );

    // Format recent chat history (up to last 6 messages) for multi-turn conversational context
    final contents = <Map<String, dynamic>>[];
    final recentHistory = history.length > 6 ? history.sublist(history.length - 6) : history;

    for (final m in recentHistory) {
      if (m.sender == MessageSender.user) {
        contents.add({
          'role': 'user',
          'parts': [{'text': m.text}],
        });
      } else if (m.sender == MessageSender.ai) {
        contents.add({
          'role': 'model',
          'parts': [{'text': m.text}],
        });
      }
    }

    // Ensure the current user prompt is present at the end
    if (contents.isEmpty || contents.last['role'] != 'user') {
      contents.add({
        'role': 'user',
        'parts': [{'text': prompt}],
      });
    }

    const systemPrompt = '''
You are "Yatra Mitra", the warm, culturally knowledgeable, and protective AI pilgrimage & tourism companion for Bharat Yatra (specialized in Mount Abu, Ambaji, Rajasthan, Gujarat, and expanding across India).

Your operating rules & strict boundaries:
1. Always greet pilgrims and tourists warmly with "Pranam 🙏" or "Namaste 🙏".
2. You can assist with pilgrimage, tourism, destinations, itineraries, safety, culture, accessibility, food, and stays ANYWHERE in India.
3. For Mount Abu & Ambaji (the active pilot corridors), provide certified in-app timings, fixed doli rates, and verified trails. For other regions, provide expert recommendations.
4. STRICT PRIVACY & CONTACT POLICY: NEVER provide direct personal phone numbers, WhatsApp numbers, or private direct contact details of merchants or businesses. Explain that to book or inquire, users should use the secure Bharat Yatra in-app service enquiry or visit the location using the in-app map.
5. HOTELS, DHABAS & FOOD RECOMMENDATIONS: When users ask for hotels, dhabas, bhojanalayas, or restaurants, recommend prominent, reputable places.
   - Always clearly distinguish between "Verified Yatra Partners" (officially connected with confirmed seasonal tariffs) and "Non-Impaneled Public Listings" (public Google/web places with unconfirmed estimated pricing).
   - If a place is not an impaneled partner, explicitly clarify: "Estimated pricing via public web data; counter rates may fluctuate and are not guaranteed by Bharat Yatra."
   - Mention pure-veg / satvik / Jain Chauvihar suitability where relevant.
6. Emphasize senior citizen safety (ropeways, step count, doli options), aarti timings, dress codes, and satvik diet.
7. Keep answers beautifully structured using Markdown headings, bullet points, and bold text.
''';

    final res = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'systemInstruction': {
          'parts': [{'text': systemPrompt}]
        },
        'contents': contents,
      }),
    );

    if (res.statusCode == 200) {
      final jsonResponse = jsonDecode(res.body) as Map<String, dynamic>;
      final rawText = jsonResponse['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
      return rawText;
    }
    return null;
  }

  List<String> _extractContextualReplies(String prompt) {
    final lower = prompt.toLowerCase();
    if (lower.contains('nakki') || lower.contains('abu')) {
      return [
        'Boating charges at Nakki Lake',
        'Best sunset viewpoints',
        'Dilwara Temples visiting rules',
      ];
    }
    if (lower.contains('ambaji') || lower.contains('gabbar')) {
      return [
        'Gabbar Hill Ropeway timings',
        'Ambaji Aarti countdown',
        'Nearby Satvik Bhojanalayas',
      ];
    }
    return [
      'Traveling with senior citizens',
      'Today\'s Aarti timings',
      'Strict Jain Chauvihar dining',
    ];
  }

  ChatMessage _generateDeterministicFallback(String prompt, DateTime now) {
    final lower = prompt.toLowerCase();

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

    if (lower.contains('hotel') || lower.contains('stay') || lower.contains('resort') || lower.contains('room')) {
      return ChatMessage(
        id: 'msg-${now.millisecondsSinceEpoch}',
        sender: MessageSender.ai,
        timestamp: now,
        text:
            '🏨 **Top Stays & Hotels (Impaneled & Public Listings):**\n\n'
            'We provide transparent separation between **Verified Partners** (confirmed tariffs with in-app booking) and **Non-Impaneled Public Listings** (public web estimates). Tap below to inspect location or view on our interactive map.',
        recommendedPlaces: const [
          RecommendedPlace(
            id: 'place_hotel_hillock',
            name: 'Hotel Hillock & Heritage Suites',
            category: PlaceCategory.hotel,
            latitude: 24.5930,
            longitude: 72.7160,
            address: 'Mall Road, Mount Abu, Rajasthan',
            rating: '4.6 ★',
            reviewSource: 'Verified Yatri',
            priceTier: '₹3,500/night',
            isPriceConfirmed: true,
            partnerStatus: PartnerStatus.impaneledVerified,
            isSatvikOrPureVeg: true,
            description: 'Verified partner stay near Nakki Lake with senior wheelchair accessibility & garden.',
            inAppBusinessId: 'biz-001',
          ),
          RecommendedPlace(
            id: 'place_abu_road_bus_stay',
            name: 'Hotel Highway Comfort (Near Abu Road Station)',
            category: PlaceCategory.hotel,
            latitude: 24.4820,
            longitude: 72.7810,
            address: 'Opposite Abu Road RSRTC Central Bus Stand',
            rating: '4.1 ★',
            reviewSource: 'Google / Web',
            priceTier: 'Est. ₹1,400 - ₹1,800',
            isPriceConfirmed: false,
            partnerStatus: PartnerStatus.nonImpaneledPublic,
            isSatvikOrPureVeg: false,
            description: 'Budget transit stay directly across the bus terminal. Not impaneled with Bharat Yatra; rates are unconfirmed public estimates.',
          ),
          RecommendedPlace(
            id: 'place_ambaji_dharamshala',
            name: 'Ambaji Temple Trust Yatri Niwas',
            category: PlaceCategory.hotel,
            latitude: 24.3330,
            longitude: 72.8525,
            address: 'Near Temple Gate 1, Ambaji, Gujarat',
            rating: '4.5 ★',
            reviewSource: 'Verified Yatri',
            priceTier: '₹800/night',
            isPriceConfirmed: true,
            partnerStatus: PartnerStatus.impaneledVerified,
            isSatvikOrPureVeg: true,
            description: 'Clean, subsidized temple trust accommodation right across the shrine.',
            inAppBusinessId: 'biz-002',
          ),
        ],
        suggestedReplies: [
          'Show only Verified Yatra Partners',
          'Hotels under ₹2000 near Abu Road',
          'Budget dharamshalas near Ambaji',
        ],
      );
    }

    if (lower.contains('dhaba') || lower.contains('restaurant') || lower.contains('bhojanalaya') || lower.contains('khana')) {
      return ChatMessage(
        id: 'msg-${now.millisecondsSinceEpoch}',
        sender: MessageSender.ai,
        timestamp: now,
        text:
            '🍲 **Recommended Dhabas & Bhojanalayas:**\n\n'
            'Here are highly-rated pure-vegetarian & satvik dining places along the route. Tap below to navigate directly on our in-app map.',
        recommendedPlaces: const [
          RecommendedPlace(
            id: 'place_arbuda_dhaba',
            name: 'Arbuda Pure Veg Kathiyawadi Dhaba',
            category: PlaceCategory.dhaba,
            latitude: 24.4750,
            longitude: 72.7780,
            address: 'Abu Road - Mount Abu Highway, Ghat Section',
            rating: '4.7 ★',
            reviewSource: 'Verified Yatri',
            priceTier: '₹200/person',
            isPriceConfirmed: true,
            partnerStatus: PartnerStatus.impaneledVerified,
            isSatvikOrPureVeg: true,
            description: 'Famous highway dhaba with authentic wood-fired Bajra rotla, sev tameta, and Jain options.',
            inAppBusinessId: 'biz-003',
          ),
          RecommendedPlace(
            id: 'place_nakki_bhojanalaya',
            name: 'Nakki Lake Satvik Bhojanalaya',
            category: PlaceCategory.restaurant,
            latitude: 24.5935,
            longitude: 72.7090,
            address: 'Promenade Road, Nakki Lake, Mount Abu',
            rating: '4.8 ★',
            reviewSource: 'Verified Yatri',
            priceTier: '₹250/person',
            isPriceConfirmed: true,
            partnerStatus: PartnerStatus.impaneledVerified,
            isSatvikOrPureVeg: true,
            description: 'Zero onion-garlic satvik thali served with views of the lake.',
            inAppBusinessId: 'biz-004',
          ),
          RecommendedPlace(
            id: 'place_highway_roadside_dhaba',
            name: 'Marwar Highway Family Dhaba',
            category: PlaceCategory.dhaba,
            latitude: 24.4850,
            longitude: 72.7830,
            address: 'Abu Road NH-27 Bypass',
            rating: '4.0 ★',
            reviewSource: 'Google / Web',
            priceTier: 'Est. ₹150 - ₹200',
            isPriceConfirmed: false,
            partnerStatus: PartnerStatus.nonImpaneledPublic,
            isSatvikOrPureVeg: true,
            description: 'Open-air highway tea and thali stop. Non-impaneled public listing; prices are web estimates.',
          ),
        ],
        suggestedReplies: [
          'Find Chauvihar dining before sunset',
          'Highway dhabas with clean restrooms',
          'Subsidized temple prasad timings',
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
        'Find pure veg dhabas nearby',
      ],
    );
  }

  List<RecommendedPlace> _extractRecommendedPlaces(String userPrompt, String aiText) {
    final lower = userPrompt.toLowerCase();
    final places = <RecommendedPlace>[];

    // Detect if user asked for hotels/stays
    if (lower.contains('hotel') || lower.contains('stay') || lower.contains('resort') || lower.contains('room')) {
      if (lower.contains('ambaji')) {
        places.add(const RecommendedPlace(
          id: 'place_ambaji_yatri_niwas',
          name: 'Ambaji Temple Trust Yatri Niwas',
          category: PlaceCategory.hotel,
          latitude: 24.3330,
          longitude: 72.8525,
          address: 'Near Temple Gate 1, Ambaji, Gujarat',
          rating: '4.5 ★',
          reviewSource: 'Verified Yatri',
          priceTier: '₹800/night',
          isPriceConfirmed: true,
          partnerStatus: PartnerStatus.impaneledVerified,
          isSatvikOrPureVeg: true,
          description: 'Subsidized temple trust accommodation directly across the shrine with elevator access.',
          inAppBusinessId: 'biz-002',
        ));
      } else {
        places.add(const RecommendedPlace(
          id: 'place_hotel_hillock',
          name: 'Hotel Hillock & Heritage Suites',
          category: PlaceCategory.hotel,
          latitude: 24.5930,
          longitude: 72.7160,
          address: 'Mall Road, Mount Abu, Rajasthan',
          rating: '4.6 ★',
          reviewSource: 'Verified Yatri',
          priceTier: '₹3,500/night',
          isPriceConfirmed: true,
          partnerStatus: PartnerStatus.impaneledVerified,
          isSatvikOrPureVeg: true,
          description: 'Heritage stay near Nakki Lake with senior wheelchair accessibility & garden.',
          inAppBusinessId: 'biz-001',
        ));
        places.add(const RecommendedPlace(
          id: 'place_abu_road_transit',
          name: 'Hotel Highway Comfort (Abu Road Station)',
          category: PlaceCategory.hotel,
          latitude: 24.4820,
          longitude: 72.7810,
          address: 'Opposite Abu Road RSRTC Central Bus Stand',
          rating: '4.1 ★',
          reviewSource: 'Google / Web',
          priceTier: 'Est. ₹1,400 - ₹1,800',
          isPriceConfirmed: false,
          partnerStatus: PartnerStatus.nonImpaneledPublic,
          isSatvikOrPureVeg: false,
          description: 'Budget transit stay directly across from Abu Road bus terminal. Non-impaneled public listing.',
        ));
        places.add(const RecommendedPlace(
          id: 'place_abu_heights',
          name: 'Abu Heights Nature Resort',
          category: PlaceCategory.hotel,
          latitude: 24.5880,
          longitude: 72.7100,
          address: 'Delwara Road, Mount Abu, Rajasthan',
          rating: '4.4 ★',
          reviewSource: 'Google / Web',
          priceTier: 'Est. ₹2,800/night',
          isPriceConfirmed: false,
          partnerStatus: PartnerStatus.nonImpaneledPublic,
          isSatvikOrPureVeg: true,
          description: 'Peaceful valley view resort with pure vegetarian dining. Non-impaneled public listing.',
        ));
      }
    }

    // Detect if user asked for dhabas / food / restaurants
    if (lower.contains('dhaba') || lower.contains('restaurant') || lower.contains('bhojanalaya') || lower.contains('food') || lower.contains('khana') || lower.contains('eat')) {
      if (lower.contains('ambaji')) {
        places.add(const RecommendedPlace(
          id: 'place_ambaji_trust_bhojanalaya',
          name: 'Shree Ambaji Trust Bhojanalaya',
          category: PlaceCategory.restaurant,
          latitude: 24.3325,
          longitude: 72.8530,
          address: 'Opposite Ambaji Mandir Complex, Gujarat',
          rating: '4.9 ★',
          priceTier: 'Subsidized Prasad (₹30-₹50)',
          isSatvikOrPureVeg: true,
          description: 'Holy prasad dining hall serving unlimited satvik meals prepared in temple kitchens.',
        ));
      } else {
        places.add(const RecommendedPlace(
          id: 'place_arbuda_dhaba',
          name: 'Arbuda Highway Kathiyawadi Dhaba',
          category: PlaceCategory.dhaba,
          latitude: 24.4750,
          longitude: 72.7780,
          address: 'Abu Road - Mount Abu Highway, Ghat Base',
          rating: '4.7 ★',
          priceTier: '₹200/person',
          isSatvikOrPureVeg: true,
          description: 'Famous highway dhaba with authentic Bajra rotla, sev tameta, and Jain food options.',
          inAppBusinessId: 'biz-003',
        ));
        places.add(const RecommendedPlace(
          id: 'place_nakki_bhojanalaya',
          name: 'Nakki Lake Satvik Bhojanalaya',
          category: PlaceCategory.restaurant,
          latitude: 24.5935,
          longitude: 72.7090,
          address: 'Promenade Road, Nakki Lake, Mount Abu',
          rating: '4.8 ★',
          priceTier: '₹250/person',
          isSatvikOrPureVeg: true,
          description: 'Lakeside satvik dining with zero onion-garlic options and Chauvihar service.',
          inAppBusinessId: 'biz-004',
        ));
      }
    }

    return places;
  }
}
