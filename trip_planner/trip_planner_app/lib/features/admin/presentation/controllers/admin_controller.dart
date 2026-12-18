import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/networking/supabase_client.dart';
import '../../data/repositories/admin_repository.dart';
import '../../domain/models/admin_models.dart';

class AdminState {
  final bool isLoading;
  final String? errorMessage;
  final AdminDashboardSummary summary;
  final List<AdminUserRow> users;
  final List<AdminBusinessRow> businesses;
  final List<AdminDestinationRow> destinations;
  final List<AdminStoryRow> stories;
  final List<AdminBookingRow> bookings;
  final List<AdminDisputeRow> disputes;
  final List<AdminCrowdReportRow> crowdReports;
  final List<AdminUpiTopupRow> upiTopups;
  final List<AdminWithdrawalRow> withdrawals;
  final List<AdminNoticeRow> notices;
  final List<AdminAuditLogRow> auditLogs;
  final List<AdminServiceHealth> healthChecks;

  const AdminState({
    this.isLoading = false,
    this.errorMessage,
    this.summary = const AdminDashboardSummary(),
    this.users = const [],
    this.businesses = const [],
    this.destinations = const [],
    this.stories = const [],
    this.bookings = const [],
    this.disputes = const [],
    this.crowdReports = const [],
    this.upiTopups = const [],
    this.withdrawals = const [],
    this.notices = const [],
    this.auditLogs = const [],
    this.healthChecks = const [],
  });

  AdminState copyWith({
    bool? isLoading,
    String? errorMessage,
    AdminDashboardSummary? summary,
    List<AdminUserRow>? users,
    List<AdminBusinessRow>? businesses,
    List<AdminDestinationRow>? destinations,
    List<AdminStoryRow>? stories,
    List<AdminBookingRow>? bookings,
    List<AdminDisputeRow>? disputes,
    List<AdminCrowdReportRow>? crowdReports,
    List<AdminUpiTopupRow>? upiTopups,
    List<AdminWithdrawalRow>? withdrawals,
    List<AdminNoticeRow>? notices,
    List<AdminAuditLogRow>? auditLogs,
    List<AdminServiceHealth>? healthChecks,
  }) {
    return AdminState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      summary: summary ?? this.summary,
      users: users ?? this.users,
      businesses: businesses ?? this.businesses,
      destinations: destinations ?? this.destinations,
      stories: stories ?? this.stories,
      bookings: bookings ?? this.bookings,
      disputes: disputes ?? this.disputes,
      crowdReports: crowdReports ?? this.crowdReports,
      upiTopups: upiTopups ?? this.upiTopups,
      withdrawals: withdrawals ?? this.withdrawals,
      notices: notices ?? this.notices,
      auditLogs: auditLogs ?? this.auditLogs,
      healthChecks: healthChecks ?? this.healthChecks,
    );
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(supabase: ref.watch(supabaseClientProvider));
});

final adminControllerProvider =
    NotifierProvider<AdminController, AdminState>(AdminController.new);

class AdminController extends Notifier<AdminState> {
  AdminRepository get _repo => ref.read(adminRepositoryProvider);

  @override
  AdminState build() {
    Future.microtask(loadAll);
    return const AdminState(isLoading: true);
  }

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final summary = await _repo.fetchSummary();
      final results = await Future.wait([
        _repo.fetchUsers(),
        _repo.fetchBusinesses(),
        _repo.fetchDestinations(),
        _repo.fetchStories(),
        _repo.fetchBookings(),
        _repo.fetchDisputes(),
        _repo.fetchCrowdReports(),
        _repo.fetchUpiTopups(),
        _repo.fetchWithdrawals(),
        _repo.fetchNotices(),
        _repo.fetchAuditLogs(),
      ]);
      final health = await _repo.checkSystemHealth();

      state = state.copyWith(
        isLoading: false,
        summary: summary,
        users: results[0] as List<AdminUserRow>,
        businesses: results[1] as List<AdminBusinessRow>,
        destinations: results[2] as List<AdminDestinationRow>,
        stories: results[3] as List<AdminStoryRow>,
        bookings: results[4] as List<AdminBookingRow>,
        disputes: results[5] as List<AdminDisputeRow>,
        crowdReports: results[6] as List<AdminCrowdReportRow>,
        upiTopups: results[7] as List<AdminUpiTopupRow>,
        withdrawals: results[8] as List<AdminWithdrawalRow>,
        notices: results[9] as List<AdminNoticeRow>,
        auditLogs: results[10] as List<AdminAuditLogRow>,
        healthChecks: health,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> updateUserRole(String userId, String role) async {
    await _repo.updateUserRole(userId, role);
    await loadAll();
  }

  Future<void> verifyBusiness(String id, bool verified, {String? notes}) async {
    await _repo.verifyBusiness(id, verified, notes: notes);
    await loadAll();
  }

  Future<void> createDestination({
    required String nameEn,
    required String stateName,
    required String circuit,
    required String descriptionEn,
  }) async {
    await _repo.createDestination(
      nameEn: nameEn,
      state: stateName,
      circuit: circuit,
      descriptionEn: descriptionEn,
    );
    await loadAll();
  }

  Future<void> moderateStory(String storyId, String action) async {
    await _repo.moderateStory(storyId, action);
    await loadAll();
  }

  Future<void> resolveDispute(String id, String status, String notes) async {
    await _repo.resolveDispute(id, status, notes);
    await loadAll();
  }

  Future<void> processWithdrawal(String id, String status) async {
    await _repo.processWithdrawal(id, status);
    await loadAll();
  }

  Future<void> publishNotice({
    required String title,
    required String body,
    required String destination,
    required String severity,
    required String sourceName,
    String? sourceUrl,
  }) async {
    await _repo.publishNotice(
      title: title,
      body: body,
      destination: destination,
      severity: severity,
      sourceName: sourceName,
      sourceUrl: sourceUrl,
    );
    await loadAll();
  }
}
