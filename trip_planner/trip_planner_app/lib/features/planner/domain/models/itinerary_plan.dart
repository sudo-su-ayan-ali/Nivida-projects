// Domain Model: ItineraryPlan & ItinerarySlot
// Follows strict JSON contract specified in docs/08-ai-and-data/output-schemas.md

import 'package:flutter/foundation.dart';

enum ActivityType {
  templeDarshan('temple_darshan'),
  sightseeing('sightseeing'),
  mealBreak('meal_break'),
  restBuffer('rest_buffer'),
  transit('transit');

  final String value;
  const ActivityType(this.value);

  static ActivityType fromString(String val) {
    return ActivityType.values.firstWhere(
      (e) => e.value == val,
      orElse: () => ActivityType.sightseeing,
    );
  }
}

@immutable
class ItinerarySlot {
  final String attractionId;
  final String attractionName;
  final String startTime;
  final String endTime;
  final ActivityType activityType;
  final String? notes;
  final String? accessibilityNote;

  const ItinerarySlot({
    required this.attractionId,
    required this.attractionName,
    required this.startTime,
    required this.endTime,
    required this.activityType,
    this.notes,
    this.accessibilityNote,
  });

  factory ItinerarySlot.fromJson(Map<String, dynamic> json) {
    return ItinerarySlot(
      attractionId: json['attraction_id'] as String? ?? 'custom-stop',
      attractionName: json['attraction_name'] as String? ?? 'Sacred Stop',
      startTime: json['start_time'] as String? ?? '09:00',
      endTime: json['end_time'] as String? ?? '10:30',
      activityType: ActivityType.fromString(
        json['activity_type'] as String? ?? '',
      ),
      notes: json['notes'] as String?,
      accessibilityNote: json['accessibility_note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'attraction_id': attractionId,
      'attraction_name': attractionName,
      'start_time': startTime,
      'end_time': endTime,
      'activity_type': activityType.value,
      if (notes != null) 'notes': notes,
      if (accessibilityNote != null) 'accessibility_note': accessibilityNote,
    };
  }
}

@immutable
class ItineraryDay {
  final int dayNumber;
  final String dateTitle;
  final List<ItinerarySlot> slots;

  const ItineraryDay({
    required this.dayNumber,
    required this.dateTitle,
    required this.slots,
  });

  factory ItineraryDay.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'] as List<dynamic>? ?? [];
    return ItineraryDay(
      dayNumber: (json['day_number'] as num?)?.toInt() ?? 1,
      dateTitle: json['date_title'] as String? ?? 'Day 1',
      slots: rawSlots
          .map((s) => ItinerarySlot.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'day_number': dayNumber,
      'date_title': dateTitle,
      'slots': slots.map((s) => s.toJson()).toList(),
    };
  }
}

@immutable
class EstimatedBudget {
  final String currency;
  final double? stayEstimate;
  final double? transitEstimate;
  final double? mealsEstimate;
  final double? activitiesEstimate;
  final double totalEstimate;

  const EstimatedBudget({
    this.currency = 'INR',
    this.stayEstimate,
    this.transitEstimate,
    this.mealsEstimate,
    this.activitiesEstimate,
    required this.totalEstimate,
  });

  factory EstimatedBudget.fromJson(Map<String, dynamic> json) {
    return EstimatedBudget(
      currency: json['currency'] as String? ?? 'INR',
      stayEstimate: (json['stay_estimate'] as num?)?.toDouble(),
      transitEstimate: (json['transit_estimate'] as num?)?.toDouble(),
      mealsEstimate: (json['meals_estimate'] as num?)?.toDouble(),
      activitiesEstimate: (json['activities_estimate'] as num?)?.toDouble(),
      totalEstimate: (json['total_estimate'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currency': currency,
      if (stayEstimate != null) 'stay_estimate': stayEstimate,
      if (transitEstimate != null) 'transit_estimate': transitEstimate,
      if (mealsEstimate != null) 'meals_estimate': mealsEstimate,
      if (activitiesEstimate != null) 'activities_estimate': activitiesEstimate,
      'total_estimate': totalEstimate,
    };
  }
}

@immutable
class ItineraryPlan {
  final String circuitName;
  final int totalDays;
  final String pacing; // 'relaxed', 'moderate', 'active'
  final EstimatedBudget estimatedBudget;
  final List<ItineraryDay> days;
  final bool isFallback;
  final List<String> warnings;

  const ItineraryPlan({
    required this.circuitName,
    required this.totalDays,
    required this.pacing,
    required this.estimatedBudget,
    required this.days,
    this.isFallback = false,
    this.warnings = const [],
  });

  factory ItineraryPlan.fromJson(Map<String, dynamic> json) {
    final rawDays = json['days'] as List<dynamic>? ?? [];
    final rawWarnings = json['warnings'] as List<dynamic>? ?? [];

    return ItineraryPlan(
      circuitName: json['circuit_name'] as String? ?? 'Sacred Circuit',
      totalDays: (json['total_days'] as num?)?.toInt() ?? 1,
      pacing: json['pacing'] as String? ?? 'relaxed',
      estimatedBudget: EstimatedBudget.fromJson(
        json['estimated_budget'] as Map<String, dynamic>? ?? {},
      ),
      days: rawDays
          .map((d) => ItineraryDay.fromJson(d as Map<String, dynamic>))
          .toList(),
      isFallback: json['is_fallback'] as bool? ?? false,
      warnings: rawWarnings.map((w) => w.toString()).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'circuit_name': circuitName,
      'total_days': totalDays,
      'pacing': pacing,
      'estimated_budget': estimatedBudget.toJson(),
      'days': days.map((d) => d.toJson()).toList(),
      'is_fallback': isFallback,
      'warnings': warnings,
    };
  }
}

@immutable
class TripPlannerRequest {
  final String startingCity;
  final String circuit; // 'mount_abu', 'ambaji', 'mount_abu_ambaji'
  final int durationDays;
  final String partyType; // 'solo', 'couple', 'family_with_elders', 'group'
  final String pacing; // 'relaxed', 'moderate', 'active'
  final String dietary; // 'any', 'vegetarian', 'jain', 'swaminarayan'
  final String budgetLevel; // 'budget', 'standard', 'comfort'
  final bool hasSeniors;

  const TripPlannerRequest({
    this.startingCity = 'Ahmedabad',
    this.circuit = 'mount_abu_ambaji',
    this.durationDays = 2,
    this.partyType = 'family_with_elders',
    this.pacing = 'relaxed',
    this.dietary = 'vegetarian',
    this.budgetLevel = 'standard',
    this.hasSeniors = true,
  });

  TripPlannerRequest copyWith({
    String? startingCity,
    String? circuit,
    int? durationDays,
    String? partyType,
    String? pacing,
    String? dietary,
    String? budgetLevel,
    bool? hasSeniors,
  }) {
    return TripPlannerRequest(
      startingCity: startingCity ?? this.startingCity,
      circuit: circuit ?? this.circuit,
      durationDays: durationDays ?? this.durationDays,
      partyType: partyType ?? this.partyType,
      pacing: pacing ?? this.pacing,
      dietary: dietary ?? this.dietary,
      budgetLevel: budgetLevel ?? this.budgetLevel,
      hasSeniors: hasSeniors ?? this.hasSeniors,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'starting_city': startingCity,
      'circuit': circuit,
      'duration_days': durationDays,
      'party_type': partyType,
      'pacing': pacing,
      'dietary': dietary,
      'budget_level': budgetLevel,
      'has_seniors': hasSeniors,
    };
  }
}
