// Riverpod Controller & State for AI Trip Planner (Task 3.4)

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/storage/offline_storage_service.dart';
import '../../domain/models/itinerary_plan.dart';
import '../../domain/repositories/planner_repository.dart';
import '../../data/repositories/planner_repository_impl.dart';
import '../../../../core/networking/supabase_client.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>((ref) {
  final SupabaseClient? supabase = ref.watch(supabaseClientProvider);
  final offlineStorage = ref.watch(offlineStorageServiceProvider);
  return PlannerRepositoryImpl(supabase, offlineStorage);
});

enum PlannerStatus { initial, generating, success, error }

class PlannerState {
  final PlannerStatus status;
  final TripPlannerRequest request;
  final ItineraryPlan? currentPlan;
  final String? errorMessage;
  final List<ItineraryPlan> savedPlans;

  const PlannerState({
    this.status = PlannerStatus.initial,
    this.request = const TripPlannerRequest(),
    this.currentPlan,
    this.errorMessage,
    this.savedPlans = const [],
  });

  PlannerState copyWith({
    PlannerStatus? status,
    TripPlannerRequest? request,
    ItineraryPlan? currentPlan,
    String? errorMessage,
    List<ItineraryPlan>? savedPlans,
  }) {
    return PlannerState(
      status: status ?? this.status,
      request: request ?? this.request,
      currentPlan: currentPlan ?? this.currentPlan,
      errorMessage: errorMessage,
      savedPlans: savedPlans ?? this.savedPlans,
    );
  }
}

class PlannerNotifier extends Notifier<PlannerState> {
  @override
  PlannerState build() {
    return const PlannerState();
  }

  void updateCircuit(String circuit) {
    state = state.copyWith(request: state.request.copyWith(circuit: circuit));
  }

  void updateDuration(int days) {
    state = state.copyWith(request: state.request.copyWith(durationDays: days));
  }

  void updatePartyType(String partyType) {
    final hasSeniors = partyType == 'family_with_elders';
    state = state.copyWith(
      request: state.request.copyWith(
        partyType: partyType,
        hasSeniors: hasSeniors,
      ),
    );
  }

  void updatePacing(String pacing) {
    state = state.copyWith(request: state.request.copyWith(pacing: pacing));
  }

  void updateDietary(String dietary) {
    state = state.copyWith(request: state.request.copyWith(dietary: dietary));
  }

  void updateHasSeniors(bool hasSeniors) {
    state = state.copyWith(request: state.request.copyWith(hasSeniors: hasSeniors));
  }

  Future<void> generateItinerary() async {
    state = state.copyWith(status: PlannerStatus.generating, errorMessage: null);

    try {
      final repository = ref.read(plannerRepositoryProvider);
      final plan = await repository.generateItinerary(state.request);
      state = state.copyWith(
        status: PlannerStatus.success,
        currentPlan: plan,
      );
    } catch (e) {
      state = state.copyWith(
        status: PlannerStatus.error,
        errorMessage: 'Failed to generate itinerary. Please try again.',
      );
    }
  }

  Future<void> saveCurrentPlan() async {
    if (state.currentPlan == null) return;
    final repository = ref.read(plannerRepositoryProvider);
    await repository.saveItinerary(state.currentPlan!);
    final updated = await repository.getSavedItineraries();
    state = state.copyWith(savedPlans: updated);
  }
}

final plannerControllerProvider =
    NotifierProvider<PlannerNotifier, PlannerState>(PlannerNotifier.new);
