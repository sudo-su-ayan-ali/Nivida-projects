// Planner Repository Implementation
// Calls Supabase Edge Function proxy with automatic zero-latency fallback to verified offline templates

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/itinerary_plan.dart';
import '../../domain/repositories/planner_repository.dart';

class PlannerRepositoryImpl implements PlannerRepository {
  final SupabaseClient? _supabaseClient;
  final List<ItineraryPlan> _savedPlans = [];

  PlannerRepositoryImpl([this._supabaseClient]);

  @override
  Future<ItineraryPlan> generateItinerary(TripPlannerRequest request) async {
    // Attempt remote Edge Function proxy invocation if client is available
    if (_supabaseClient != null) {
      try {
        final res = await _supabaseClient.functions.invoke(
          'generate-itinerary',
          body: request.toJson(),
        );

        if (res.status == 200 && res.data != null) {
          final data = res.data is String ? jsonDecode(res.data as String) : res.data;
          return ItineraryPlan.fromJson(data as Map<String, dynamic>);
        }
      } catch (e) {
        debugPrint('PlannerRepositoryImpl: Remote Edge Function error ($e). Falling back to local template.');
      }
    }

    // Failover to deterministic offline curated template (Task 3.3)
    return _buildDeterministicTemplate(request);
  }

  @override
  Future<List<ItineraryPlan>> getSavedItineraries() async {
    return List.unmodifiable(_savedPlans);
  }

  @override
  Future<void> saveItinerary(ItineraryPlan plan) async {
    _savedPlans.add(plan);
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
