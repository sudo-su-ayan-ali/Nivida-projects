// Planner Repository Implementation
// Calls Supabase Edge Function proxy with automatic zero-latency fallback to verified offline templates

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/app_secrets_service.dart';
import '../../../../core/storage/offline_storage_service.dart';
import '../../domain/models/itinerary_plan.dart';
import '../../domain/repositories/planner_repository.dart';

class PlannerRepositoryImpl implements PlannerRepository {
  final SupabaseClient? _supabaseClient;
  final OfflineStorageService? _offlineStorage;
  final List<ItineraryPlan> _savedPlans = [];

  PlannerRepositoryImpl([this._supabaseClient, this._offlineStorage]);

  @override
  Future<List<ItineraryPlan>> getSavedItineraries() async {
    if (_offlineStorage != null) {
      final cached = await _offlineStorage.getCachedItineraries();
      if (cached.isNotEmpty) return cached;
    }
    return List.unmodifiable(_savedPlans);
  }

  @override
  Future<void> saveItinerary(ItineraryPlan plan) async {
    _savedPlans.add(plan);
    if (_offlineStorage != null) {
      await _offlineStorage.saveItinerary(plan);
    }
  }

  @override
  Future<ItineraryPlan> generateItinerary(TripPlannerRequest request) async {
    // 1. Try Live Gemini AI generation
    try {
      final livePlan = await _generateWithGemini(request);
      if (livePlan != null && livePlan.days.isNotEmpty) {
        return livePlan;
      }
    } catch (e) {
      debugPrint('PlannerRepositoryImpl: Gemini generation note: $e');
    }

    // 2. Attempt remote Edge Function proxy invocation if client is available
    if (_supabaseClient != null) {
      try {
        final res = await _supabaseClient.functions.invoke(
          'generate-itinerary',
          body: request.toJson(),
        );

        if (res.status == 200 && res.data != null) {
          final data = res.data is String ? jsonDecode(res.data as String) : res.data;
          final plan = ItineraryPlan.fromJson(data as Map<String, dynamic>);
          if (plan.days.isNotEmpty) return plan;
        }
      } catch (e) {
        debugPrint('PlannerRepositoryImpl: Edge Function error ($e). Falling back.');
      }
    }

    // 3. Failover to deterministic offline curated template (Task 3.3)
    return _buildDeterministicTemplate(request);
  }

  Future<ItineraryPlan?> _generateWithGemini(TripPlannerRequest req) async {
    final prompt = '''
You are Bharat Yatra AI Pilgrimage Planner.
Generate a structured ${req.durationDays}-day pilgrimage itinerary for circuit "${req.circuit}".
Party: ${req.partyType}. Pacing: ${req.pacing}. Dietary: ${req.dietary}. Seniors: ${req.hasSeniors}.
Output MUST be strict JSON conforming to:
{
  "circuit_name": "Mount Abu & Ambaji Sacred Pilgrimage",
  "total_days": ${req.durationDays},
  "pacing": "${req.pacing}",
  "estimated_budget": {
    "currency": "INR",
    "stay_estimate": 3000,
    "transit_estimate": 1500,
    "meals_estimate": 1200,
    "activities_estimate": 300,
    "total_estimate": 6000
  },
  "days": [
    {
      "day_number": 1,
      "date_title": "Day 1: Sacred Darshan",
      "slots": [
        {
          "attraction_id": "ambaji-mata-temple",
          "attraction_name": "Shri Arasuri Ambaji Mata Temple",
          "start_time": "08:30",
          "end_time": "11:00",
          "activity_type": "temple_darshan",
          "notes": "Morning Aarti and Darshan of sacred Viso Yantra",
          "accessibility_note": "Ramp access available"
        },
        {
          "attraction_id": "bhojanalaya-lunch",
          "attraction_name": "Satvik Temple Bhojanalaya",
          "start_time": "11:30",
          "end_time": "13:00",
          "activity_type": "meal_break",
          "notes": "Lunch break during midday temple closure",
          "accessibility_note": "Rest seating available"
        },
        {
          "attraction_id": "gabbar-hill",
          "attraction_name": "Gabbar Hill (Akhand Jyot)",
          "start_time": "14:00",
          "end_time": "16:30",
          "activity_type": "temple_darshan",
          "notes": "Original Shaktipeeth darshan via Ropeway",
          "accessibility_note": "Udan Khatola (Ropeway) recommended for elders"
        }
      ]
    }
  ]
}
Return only JSON.
''';

    final url = Uri.parse(
      final geminiApiKey = await AppSecretsService.getSecret(
        'gemini_api_key',
        client: _supabaseClient,
      );
      if (geminiApiKey == null || geminiApiKey.isEmpty) {
        throw Exception('gemini_api_key not configured in Supabase');
      }
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$geminiApiKey',
    );

    final res = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json'},
      }),
    );

    if (res.statusCode == 200) {
      final jsonResponse = jsonDecode(res.body) as Map<String, dynamic>;
      final rawText = jsonResponse['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
      if (rawText != null) {
        final parsed = jsonDecode(rawText) as Map<String, dynamic>;
        final plan = ItineraryPlan.fromJson(parsed);
        if (plan.days.isNotEmpty) {
          return plan;
        }
      }
    }
    return null;
  }


  // -------------------------------------------------------------
  // Deterministic Curated Fallbacks with Sacred Rules Applied
  // -------------------------------------------------------------
  ItineraryPlan _buildDeterministicTemplate(TripPlannerRequest req) {
    if (req.circuit == 'mount_abu' || (req.durationDays == 1 && req.circuit != 'ambaji')) {
      return _buildMountAbu1Day(req);
    } else if (req.circuit == 'ambaji') {
      return _buildAmbaji1Day(req);
    } else {
      return _buildCircuit2Day(req);
    }
  }

  ItineraryPlan _buildMountAbu1Day(TripPlannerRequest req) {
    return ItineraryPlan(
      circuitName: 'Spiritual Mount Abu Heritage Circuit',
      totalDays: 1,
      pacing: req.pacing,
      isFallback: true,
      estimatedBudget: const EstimatedBudget(
        currency: 'INR',
        stayEstimate: 1500,
        transitEstimate: 800,
        mealsEstimate: 600,
        activitiesEstimate: 100,
        totalEstimate: 3000,
      ),
      warnings: req.hasSeniors
          ? const ['Mandatory 45-minute rest buffers included after marble temple walking.']
          : const [],
      days: [
        ItineraryDay(
          dayNumber: 1,
          dateTitle: 'Sacred Jain Temples & Nakki Lake',
          slots: [
            const ItinerarySlot(
              attractionId: 'dilwara-jain-temples',
              attractionName: 'Dilwara Jain Temples',
              startTime: '09:00',
              endTime: '11:30',
              activityType: ActivityType.templeDarshan,
              notes: 'Exquisite 11th-13th century marble carvings. Free photography strictly prohibited inside temple sanctum.',
              accessibilityNote: 'Ramps available in entry courtyard.',
            ),
            const ItinerarySlot(
              attractionId: 'lunch-abu',
              attractionName: 'Traditional Rajasthani & Jain Bhojanalaya',
              startTime: '11:45',
              endTime: '13:30',
              activityType: ActivityType.mealBreak,
              notes: 'Pure vegetarian thali lunch during midday temple recess.',
              accessibilityNote: 'Full sit-down meal rest buffer.',
            ),
            const ItinerarySlot(
              attractionId: 'nakki-lake',
              attractionName: 'Nakki Lake & Toad Rock',
              startTime: '15:00',
              endTime: '17:00',
              activityType: ActivityType.sightseeing,
              notes: 'Sacred lake promenade and leisurely pedal boating.',
              accessibilityNote: 'Level promenade, wheelchair accessible.',
            ),
            ItinerarySlot(
              attractionId: 'sunset-point',
              attractionName: 'Sunset Point Mount Abu',
              startTime: '17:30',
              endTime: '19:00',
              activityType: ActivityType.sightseeing,
              notes: 'Dusk panorama over the Aravalli peaks.',
              accessibilityNote: req.hasSeniors
                  ? 'Horse or pram transport available to bypass 1 km incline walk.'
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  ItineraryPlan _buildAmbaji1Day(TripPlannerRequest req) {
    return ItineraryPlan(
      circuitName: 'Sacred Ambaji Shaktipeeth Darshan',
      totalDays: 1,
      pacing: req.pacing,
      isFallback: true,
      estimatedBudget: const EstimatedBudget(
        currency: 'INR',
        stayEstimate: 1200,
        transitEstimate: 600,
        mealsEstimate: 500,
        activitiesEstimate: 150,
        totalEstimate: 2450,
      ),
      warnings: const [
        'Temple Rajbhog closure window (11:30 AM - 12:30 PM) strictly avoided for darshan scheduling.'
      ],
      days: [
        ItineraryDay(
          dayNumber: 1,
          dateTitle: 'Divine Shakti Darshan & Gabbar Hill',
          slots: [
            const ItinerarySlot(
              attractionId: 'ambaji-mata-temple',
              attractionName: 'Shri Arasuri Ambaji Mata Temple',
              startTime: '08:30',
              endTime: '11:00',
              activityType: ActivityType.templeDarshan,
              notes: 'Darshan of sacred Viso Yantra. White dress code decorum.',
              accessibilityNote: 'Ground-level ramp access with wheelchair escorts.',
            ),
            const ItinerarySlot(
              attractionId: 'lunch-ambaji',
              attractionName: 'Bhojanalaya Satvik Lunch',
              startTime: '11:30',
              endTime: '13:00',
              activityType: ActivityType.mealBreak,
              notes: 'Temple prasad lunch during Rajbhog sanctum recess.',
              accessibilityNote: 'Mandatory midday rest buffer.',
            ),
            ItinerarySlot(
              attractionId: 'gabbar-hill',
              attractionName: 'Gabbar Hill via Udan Khatola (Ropeway)',
              startTime: '14:00',
              endTime: '16:30',
              activityType: ActivityType.templeDarshan,
              notes: 'Original Shaktipeeth Akhand Jyot on hilltop.',
              accessibilityNote: req.hasSeniors
                  ? 'Ropeway tickets recommended; completely avoids 999 steep stairs.'
                  : 'Ropeway and stairway ascent available.',
            ),
            const ItinerarySlot(
              attractionId: 'koteshwar-mahadev',
              attractionName: 'Koteshwar Mahadev & Saraswati Origin',
              startTime: '17:00',
              endTime: '18:30',
              activityType: ActivityType.sightseeing,
              notes: 'Ancient Shiva temple where the sacred river flows from Gomukh.',
              accessibilityNote: 'Peaceful evening atmosphere, gentle slope.',
            ),
          ],
        ),
      ],
    );
  }

  ItineraryPlan _buildCircuit2Day(TripPlannerRequest req) {
    return ItineraryPlan(
      circuitName: 'Mount Abu & Ambaji 2-Day Cross-Border Pilgrimage',
      totalDays: 2,
      pacing: req.pacing,
      isFallback: true,
      estimatedBudget: const EstimatedBudget(
        currency: 'INR',
        stayEstimate: 3000,
        transitEstimate: 2200,
        mealsEstimate: 1400,
        activitiesEstimate: 400,
        totalEstimate: 7000,
      ),
      warnings: const [
        'Transit between Mount Abu and Ambaji allocated 2.5 hours through ghat roads.',
        'Temple closure between 11:30 AM and 12:30 PM factored into Day 1.',
      ],
      days: [
        const ItineraryDay(
          dayNumber: 1,
          dateTitle: 'Day 1: Ambaji Shaktipeeth & Ghat Ascent',
          slots: [
            ItinerarySlot(
              attractionId: 'ambaji-mata-temple',
              attractionName: 'Shri Arasuri Ambaji Mata Temple',
              startTime: '08:30',
              endTime: '11:00',
              activityType: ActivityType.templeDarshan,
              notes: 'Morning darshan before midday Rajbhog closure.',
              accessibilityNote: 'Wheelchair access available.',
            ),
            ItinerarySlot(
              attractionId: 'lunch-ambaji',
              attractionName: 'Satvik Bhojan & Rest',
              startTime: '11:30',
              endTime: '13:00',
              activityType: ActivityType.mealBreak,
              notes: 'Bhojanalaya lunch during temple recess.',
              accessibilityNote: 'Midday rest buffer.',
            ),
            ItinerarySlot(
              attractionId: 'gabbar-hill',
              attractionName: 'Gabbar Hill Ropeway (Udan Khatola)',
              startTime: '13:30',
              endTime: '15:30',
              activityType: ActivityType.templeDarshan,
              notes: 'Ropeway ascent to view the sacred Akhand Jyot.',
              accessibilityNote: 'Ropeway avoids 999 stairs for elders.',
            ),
            ItinerarySlot(
              attractionId: 'ghat-transit',
              attractionName: 'Scenic Ghat Transit to Mount Abu',
              startTime: '16:00',
              endTime: '18:30',
              activityType: ActivityType.transit,
              notes:
                  'Interstate drive across Gujarat-Rajasthan border (50 km mountain road).',
              accessibilityNote:
                  'Air-conditioned vehicle recommended for hill curves.',
            ),
          ],
        ),
        const ItineraryDay(
          dayNumber: 2,
          dateTitle: 'Day 2: Mount Abu Dilwara Temples & Lake',
          slots: [
            ItinerarySlot(
              attractionId: 'dilwara-jain-temples',
              attractionName: 'Dilwara Jain Temples',
              startTime: '09:00',
              endTime: '11:30',
              activityType: ActivityType.templeDarshan,
              notes:
                  'Marble carving tour. Open to general visitors from 12 noon or guided temple permission.',
              accessibilityNote: 'Courtyard ramps available.',
            ),
            ItinerarySlot(
              attractionId: 'lunch-nakki',
              attractionName: 'Pure Veg Rajasthani Lunch',
              startTime: '12:00',
              endTime: '13:30',
              activityType: ActivityType.mealBreak,
              notes: 'Traditional lunch at Nakki market.',
              accessibilityNote: 'Relaxed dining buffer.',
            ),
            ItinerarySlot(
              attractionId: 'nakki-lake',
              attractionName: 'Nakki Lake Boating & Stroll',
              startTime: '14:30',
              endTime: '16:30',
              activityType: ActivityType.sightseeing,
              notes: 'Scenic boat ride under the shade of Toad Rock.',
              accessibilityNote: 'Flat lakeside walking path.',
            ),
            ItinerarySlot(
              attractionId: 'sunset-point',
              attractionName: 'Sunset Point Panorama',
              startTime: '17:00',
              endTime: '18:45',
              activityType: ActivityType.sightseeing,
              notes: 'Vibrant sunset across the valleys.',
              accessibilityNote:
                  'Elderly mobility transport options available on spot.',
            ),
          ],
        ),
      ],
    );
  }
}
