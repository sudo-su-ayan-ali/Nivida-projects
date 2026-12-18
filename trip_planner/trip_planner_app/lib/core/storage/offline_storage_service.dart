import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/discovery/domain/models/attraction_model.dart';
import '../../features/discovery/domain/models/destination_model.dart';
import '../../features/planner/domain/models/itinerary_plan.dart';
import 'sync_mutation.dart';

/// OfflineStorageService handles high-performance persistent caching
/// for destinations, attractions, offline itineraries, and the mutation sync queue.
/// Compatible with Android, Web, Linux, and iOS.
class OfflineStorageService {
  final SharedPreferences? prefs;

  OfflineStorageService({this.prefs});

  static const String keyDestinations = 'bharat_yatra_cached_destinations';
  static const String keyAttractions = 'bharat_yatra_cached_attractions';
  static const String keyItineraries = 'bharat_yatra_cached_itineraries';
  static const String keySyncQueue = 'bharat_yatra_sync_queue';
  static const String keyLastSync = 'bharat_yatra_last_sync_time';

  Future<SharedPreferences> _getPrefs() async {
    return prefs ?? await SharedPreferences.getInstance();
  }

  // --- DESTINATIONS CACHE ---
  Future<void> saveDestinations(List<DestinationModel> destinations) async {
    final prefs = await _getPrefs();
    final jsonList = destinations.map((d) => d.toJson()).toList();
    await prefs.setString(keyDestinations, jsonEncode(jsonList));
  }

  Future<List<DestinationModel>> getCachedDestinations() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(keyDestinations);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => DestinationModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // --- ATTRACTIONS CACHE ---
  Future<void> saveAttractions(List<AttractionModel> attractions) async {
    final prefs = await _getPrefs();
    final jsonList = attractions.map((a) => a.toJson()).toList();
    await prefs.setString(keyAttractions, jsonEncode(jsonList));
  }

  Future<List<AttractionModel>> getCachedAttractions() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(keyAttractions);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => AttractionModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // --- ITINERARIES CACHE ---
  Future<void> saveItinerary(ItineraryPlan plan) async {
    final prefs = await _getPrefs();
    final currentList = await getCachedItineraries();
    final updatedList = [
      plan,
      ...currentList.where((p) => p.circuitName != plan.circuitName || p.totalDays != plan.totalDays),
    ];
    final jsonList = updatedList.map((p) => p.toJson()).toList();
    await prefs.setString(keyItineraries, jsonEncode(jsonList));
  }

  Future<List<ItineraryPlan>> getCachedItineraries() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(keyItineraries);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => ItineraryPlan.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // --- SYNC MUTATION QUEUE ---
  Future<void> enqueueMutation(SyncMutation mutation) async {
    final prefs = await _getPrefs();
    final current = await getPendingMutations();
    final updated = [...current, mutation];
    final jsonList = updated.map((m) => m.toMap()).toList();
    await prefs.setString(keySyncQueue, jsonEncode(jsonList));
  }

  Future<List<SyncMutation>> getPendingMutations() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(keySyncQueue);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => SyncMutation.fromMap(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> removeMutation(String mutationId) async {
    final prefs = await _getPrefs();
    final current = await getPendingMutations();
    final updated = current.where((m) => m.id != mutationId).toList();
    final jsonList = updated.map((m) => m.toMap()).toList();
    await prefs.setString(keySyncQueue, jsonEncode(jsonList));
  }

  // --- SYNC METADATA ---
  Future<void> setLastSyncTime(DateTime time) async {
    final prefs = await _getPrefs();
    await prefs.setString(keyLastSync, time.toIso8601String());
  }

  Future<DateTime?> getLastSyncTime() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(keyLastSync);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> clearAllCache() async {
    final prefs = await _getPrefs();
    await prefs.remove(keyDestinations);
    await prefs.remove(keyAttractions);
    await prefs.remove(keyItineraries);
    await prefs.remove(keySyncQueue);
    await prefs.remove(keyLastSync);
  }
}

final offlineStorageServiceProvider = Provider<OfflineStorageService>((ref) {
  return OfflineStorageService();
});
