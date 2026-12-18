import '../models/attraction_model.dart';
import '../models/destination_model.dart';

abstract class DiscoveryRepository {
  /// Fetches all active pilot destinations / circuits (e.g. Mount Abu, Ambaji).
  Future<List<DestinationModel>> getDestinations();

  /// Fetches attractions filtered optionally by destination circuit and/or category.
  Future<List<AttractionModel>> getAttractions({
    String? destinationId,
    String? category,
  });

  /// Fetches attractions sorted by geographic distance to pilgrim's current coordinates.
  Future<List<AttractionModel>> getNearbyAttractions({
    required double userLat,
    required double userLng,
    double radiusKm = 100.0,
    String? category,
    String? destinationId,
  });

  /// Fetches single attraction by unique identifier.
  Future<AttractionModel?> getAttractionById(String id);

  /// Performs live Google / Gemini intelligence search across all of India
  /// for destinations and attractions not found in the local catalog.
  Future<List<AttractionModel>> searchPanIndiaLive(String query);
}
