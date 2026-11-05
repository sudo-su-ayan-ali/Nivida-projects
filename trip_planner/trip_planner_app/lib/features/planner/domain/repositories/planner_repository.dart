// Planner Repository Contract
import '../models/itinerary_plan.dart';

abstract class PlannerRepository {
  Future<ItineraryPlan> generateItinerary(TripPlannerRequest request);
  Future<List<ItineraryPlan>> getSavedItineraries();
  Future<void> saveItinerary(ItineraryPlan plan);
}
