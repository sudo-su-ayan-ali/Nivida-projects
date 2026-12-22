import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/networking/supabase_client.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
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
  final List<AdminAttractionRow> attractions;
  final List<AdminSponsoredAdRow> sponsoredAds;
  final List<AdminSupportReportRow> supportReports;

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
    this.attractions = const [],
    this.sponsoredAds = const [],
    this.supportReports = const [],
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
    List<AdminAttractionRow>? attractions,
    List<AdminSponsoredAdRow>? sponsoredAds,
    List<AdminSupportReportRow>? supportReports,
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
      attractions: attractions ?? this.attractions,
      sponsoredAds: sponsoredAds ?? this.sponsoredAds,
      supportReports: supportReports ?? this.supportReports,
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
  RealtimeChannel? _liveChannel;
  Timer? _debounce;

  @override
  AdminState build() {
    ref.onDispose(() {
      _debounce?.cancel();
      final channel = _liveChannel;
      if (channel != null) {
        ref.read(supabaseClientProvider)?.removeChannel(channel);
        _liveChannel = null;
      }
    });

    final user = ref.watch(currentUserProvider);
    final isOperator = user != null &&
        (user.role == 'platform_admin' || user.role == 'content_moderator');
    if (user != null && !isOperator) {
      return const AdminState();
    }
    Future.microtask(() {
      _subscribeRealtime();
      loadAll();
    });
    return const AdminState(isLoading: true);
  }

  void _subscribeRealtime() {
    final client = ref.read(supabaseClientProvider);
    if (client == null || client.auth.currentSession == null || _liveChannel != null) {
      return;
    }
    try {
      final channel = client.channel('admin-live-sync');
      for (final table in const [
        'profiles',
        'businesses',
        'destinations',
        'attractions',
        'yatra_stories',
        'bookings',
        'disputes',
        'yatra_upi_topups',
        'yatra_withdrawal_requests',
        'official_notices',
        'sponsored_ads',
        'support_reports',
      ]) {
        channel.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 800), () {
              loadAll();
            });
          },
        );
      }
      channel.subscribe();
      _liveChannel = channel;
    } catch (_) {
      // Realtime is best-effort; manual refresh remains available.
    }
  }

  Future<void> loadAll() async {
    final client = ref.read(supabaseClientProvider);
    if (client != null && client.auth.currentSession == null) {
      state = state.copyWith(isLoading: false, errorMessage: null);
      return;
    }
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
        _repo.fetchAttractions(),
        _repo.fetchAds(),
        _repo.fetchSupportReports(),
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
        attractions: results[11] as List<AdminAttractionRow>,
        sponsoredAds: results[12] as List<AdminSponsoredAdRow>,
        supportReports: results[13] as List<AdminSupportReportRow>,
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

  Future<void> settlePrediction(
    String marketId,
    String winningOption, {
    String? notes,
  }) async {
    await _repo.settlePrediction(marketId, winningOption, notes: notes);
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

  Future<void> createAttraction({
    required String nameEn,
    required String category,
    String? openingHours,
    bool wheelchairAccessible = false,
  }) async {
    await _repo.createAttraction(
      nameEn: nameEn,
      category: category,
      openingHours: openingHours,
      wheelchairAccessible: wheelchairAccessible,
    );
    await loadAll();
  }

  Future<void> deleteAttraction(String id) async {
    await _repo.deleteAttraction(id);
    await loadAll();
  }

  Future<void> createAd({
    required String title,
    required String sponsorName,
    required String placement,
    required String destinationName,
    String? imageUrl,
    String? targetUrl,
  }) async {
    await _repo.createAd(
      title: title,
      sponsorName: sponsorName,
      placement: placement,
      destinationName: destinationName,
      imageUrl: imageUrl,
      targetUrl: targetUrl,
    );
    await loadAll();
  }

  Future<void> toggleAd(String adId, bool active) async {
    await _repo.toggleAd(adId, active);
    await loadAll();
  }

  Future<void> replySupportReport(
    String reportId,
    String status,
    String reply,
  ) async {
    await _repo.replySupportReport(reportId, status, reply);
    await loadAll();
  }

  Future<int> bulkVerifyPendingBusinesses() async {
    final count = await _repo.bulkVerifyPendingBusinesses();
    await loadAll();
    return count;
  }
}
