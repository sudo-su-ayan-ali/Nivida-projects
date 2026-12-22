import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/admin_models.dart';

class AdminRepository {
  final SupabaseClient? supabase;

  AdminRepository({this.supabase});

  Future<AdminDashboardSummary> fetchSummary() async {
    if (supabase == null) {
      return const AdminDashboardSummary(
        totalUsers: 12,
        totalBusinesses: 6,
        pendingBusinesses: 2,
        totalDestinations: 5,
        totalAttractions: 18,
        totalStories: 14,
        totalBookings: 9,
        openDisputes: 1,
        pendingWithdrawals: 1,
        upiTopupsInr: 1500,
        activePredictions: 2,
        activeNotices: 2,
      );
    }
    try {
      final res = await supabase!.rpc<Map<String, dynamic>>(
        'admin_dashboard_summary',
      );
      return AdminDashboardSummary.fromJson(res);
    } catch (e) {
      debugPrint('AdminRepository.fetchSummary error: $e');
      rethrow;
    }
  }

  Future<List<AdminUserRow>> fetchUsers() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('profiles')
        .select('id, email, username, full_name, home_city, role, profile_completed, created_at')
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List)
        .map((r) => AdminUserRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_update_user_role',
      params: {'p_user_id': userId, 'p_new_role': newRole},
    );
  }

  Future<List<AdminBusinessRow>> fetchBusinesses() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('businesses')
        .select()
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List)
        .map((r) => AdminBusinessRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> verifyBusiness(String businessId, bool verified, {String? notes}) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_verify_business',
      params: {
        'p_business_id': businessId,
        'p_verified': verified,
        'p_notes': ?notes,
      },
    );
  }

  Future<List<AdminDestinationRow>> fetchDestinations() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('destinations')
        .select('id, name_en, state, circuit, is_active')
        .order('name_en', ascending: true)
        .limit(100);
    return (rows as List)
        .map((r) =>
            AdminDestinationRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> createDestination({
    required String nameEn,
    required String state,
    required String circuit,
    required String descriptionEn,
  }) async {
    if (supabase == null) return;
    await supabase!.from('destinations').insert({
      'name_en': nameEn.trim(),
      'name_hi': nameEn.trim(),
      'name_gu': nameEn.trim(),
      'state': state.trim(),
      'circuit': circuit.trim(),
      'description_en': descriptionEn.trim(),
      'coordinates': 'SRID=4326;POINT(78.9629 20.5937)',
      'is_active': true,
    });
  }

  Future<List<AdminStoryRow>> fetchStories() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('yatra_stories')
        .select('id, title, author_name, target_destination, media_type, is_verified, likes_count, created_at')
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List)
        .map((r) => AdminStoryRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> moderateStory(String storyId, String action) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_moderate_story',
      params: {'p_story_id': storyId, 'p_action': action},
    );
  }

  Future<List<AdminBookingRow>> fetchBookings() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('bookings')
        .select('id, service_type, business_id, total_amount, status, razorpay_payment_id, created_at')
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List)
        .map((r) => AdminBookingRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<List<AdminDisputeRow>> fetchDisputes() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('disputes')
        .select('id, booking_id, reason, description, status, resolution_notes')
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List)
        .map((r) => AdminDisputeRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> resolveDispute(
    String disputeId,
    String status,
    String notes,
  ) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_resolve_dispute',
      params: {
        'p_dispute_id': disputeId,
        'p_status': status,
        'p_resolution_notes': notes,
      },
    );
  }

  Future<List<AdminCrowdReportRow>> fetchCrowdReports() async {
    if (supabase == null) return [];
    try {
      final rows = await supabase!
          .from('crowd_reports')
          .select()
          .order('created_at', ascending: false)
          .limit(60);
      return (rows as List)
          .map((r) =>
              AdminCrowdReportRow.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('AdminRepository.fetchCrowdReports error: $e');
      rethrow;
    }
  }

  Future<List<AdminUpiTopupRow>> fetchUpiTopups() async {
    if (supabase == null) return [];
    try {
      final rows = await supabase!
          .from('yatra_upi_topups')
          .select()
          .order('created_at', ascending: false)
          .limit(60);
      return (rows as List)
          .map((r) =>
              AdminUpiTopupRow.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('AdminRepository.fetchUpiTopups error: $e');
      rethrow;
    }
  }

  Future<List<AdminWithdrawalRow>> fetchWithdrawals() async {
    if (supabase == null) return [];
    try {
      final rows = await supabase!
          .from('yatra_withdrawal_requests')
          .select()
          .order('created_at', ascending: false)
          .limit(60);
      return (rows as List)
          .map((r) =>
              AdminWithdrawalRow.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('AdminRepository.fetchWithdrawals error: $e');
      rethrow;
    }
  }

  Future<void> processWithdrawal(String withdrawalId, String status) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_process_withdrawal',
      params: {'p_withdrawal_id': withdrawalId, 'p_status': status},
    );
  }

  Future<void> settlePrediction(
    String marketId,
    String winningOption, {
    String? notes,
  }) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_settle_prediction',
      params: {
        'p_market_id': marketId,
        'p_winning_option': winningOption,
        'p_notes': ?notes,
      },
    );
  }

  Future<List<AdminNoticeRow>> fetchNotices() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('official_notices')
        .select()
        .order('created_at', ascending: false)
        .limit(60);
    return (rows as List)
        .map((r) => AdminNoticeRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> publishNotice({
    required String title,
    required String body,
    required String destination,
    required String severity,
    required String sourceName,
    String? sourceUrl,
  }) async {
    if (supabase == null) return;
    await supabase!.rpc<String>(
      'admin_publish_notice',
      params: {
        'p_title': title,
        'p_body': body,
        'p_destination': destination,
        'p_severity': severity,
        'p_source_name': sourceName,
        if (sourceUrl != null && sourceUrl.trim().isNotEmpty)
          'p_source_url': sourceUrl.trim(),
      },
    );
  }

  Future<List<AdminAuditLogRow>> fetchAuditLogs() async {
    if (supabase == null) return [];
    final rows = await supabase!
        .from('admin_audit_logs')
        .select()
        .order('created_at', ascending: false)
        .limit(100);
    return (rows as List)
        .map((r) =>
            AdminAuditLogRow.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<List<AdminServiceHealth>> checkSystemHealth() async {
    final results = <AdminServiceHealth>[];
    if (supabase == null) {
      return const [
        AdminServiceHealth(
          name: 'Supabase PostgreSQL',
          healthy: false,
          latencyMs: 0,
          detail: 'Offline / Not initialized',
        ),
      ];
    }

    // 1. PostgreSQL check
    final dbSw = Stopwatch()..start();
    try {
      await supabase!.from('destinations').select('id').limit(1);
      dbSw.stop();
      results.add(AdminServiceHealth(
        name: 'Supabase PostgreSQL & RLS',
        healthy: true,
        latencyMs: dbSw.elapsedMilliseconds,
        detail: 'Connected',
      ));
    } catch (e) {
      dbSw.stop();
      results.add(AdminServiceHealth(
        name: 'Supabase PostgreSQL & RLS',
        healthy: false,
        latencyMs: dbSw.elapsedMilliseconds,
        detail: e.toString(),
      ));
    }

    // 2. Razorpay Order Edge Function check
    final rzpSw = Stopwatch()..start();
    try {
      final res = await supabase!.functions.invoke(
        'create-razorpay-order',
        body: {'booking_id': 'health-check', 'amount_inr': 10},
      );
      rzpSw.stop();
      results.add(AdminServiceHealth(
        name: 'Edge: create-razorpay-order',
        healthy: res.status < 500,
        latencyMs: rzpSw.elapsedMilliseconds,
        detail: 'HTTP ${res.status} (endpoint reachable)',
      ));
    } catch (e) {
      rzpSw.stop();
      results.add(AdminServiceHealth(
        name: 'Edge: create-razorpay-order',
        healthy: false,
        latencyMs: rzpSw.elapsedMilliseconds,
        detail: e.toString(),
      ));
    }

    // 3. Gemini Proxy Edge Function check
    final aiSw = Stopwatch()..start();
    try {
      final res = await supabase!.functions.invoke(
        'gemini-proxy',
        body: {
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': 'ping'}
              ]
            }
          ]
        },
      );
      aiSw.stop();
      results.add(AdminServiceHealth(
        name: 'Edge: gemini-proxy (AI)',
        healthy: res.status < 500,
        latencyMs: aiSw.elapsedMilliseconds,
        detail: 'HTTP ${res.status} (endpoint reachable)',
      ));
    } catch (e) {
      aiSw.stop();
      results.add(AdminServiceHealth(
        name: 'Edge: gemini-proxy (AI)',
        healthy: false,
        latencyMs: aiSw.elapsedMilliseconds,
        detail: e.toString(),
      ));
    }

    // 4. Razorpay Verify Edge Function check
    final verifySw = Stopwatch()..start();
    try {
      final res = await supabase!.functions.invoke(
        'verify-razorpay-payment',
        body: {
          'razorpay_order_id': 'order_health_01',
          'razorpay_payment_id': 'pay_health_01',
        },
      );
      verifySw.stop();
      results.add(AdminServiceHealth(
        name: 'Edge: verify-razorpay-payment',
        healthy: res.status < 500,
        latencyMs: verifySw.elapsedMilliseconds,
        detail: 'HTTP ${res.status} (endpoint reachable)',
      ));
    } catch (e) {
      verifySw.stop();
      results.add(AdminServiceHealth(
        name: 'Edge: verify-razorpay-payment',
        healthy: false,
        latencyMs: verifySw.elapsedMilliseconds,
        detail: e.toString(),
      ));
    }

    return results;
  }

  Future<List<AdminAttractionRow>> fetchAttractions() async {
    if (supabase == null) return [];
    try {
      final rows = await supabase!
          .from('attractions')
          .select('id, name_en, category, destination_id, opening_time, closing_time, wheelchair_accessible, ropeway_available')
          .order('name_en', ascending: true)
          .limit(100);
      return (rows as List)
          .map((r) =>
              AdminAttractionRow.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('AdminRepository.fetchAttractions error: $e');
      rethrow;
    }
  }

  Future<void> createAttraction({
    required String nameEn,
    required String category,
    String? destinationId,
    String? openingHours,
    bool wheelchairAccessible = false,
  }) async {
    if (supabase == null) return;
    var destId = destinationId;
    if (destId == null || destId.isEmpty) {
      final first = await supabase!
          .from('destinations')
          .select('id')
          .limit(1)
          .maybeSingle();
      destId = first?['id'] as String?;
    }
    if (destId == null || destId.isEmpty) {
      throw StateError('Create a destination before adding an attraction.');
    }
    final hours = _parseOpeningHours(openingHours);
    await supabase!.from('attractions').insert({
      'destination_id': destId,
      'name_en': nameEn.trim(),
      'name_hi': nameEn.trim(),
      'name_gu': nameEn.trim(),
      'category': category,
      'coordinates': 'SRID=4326;POINT(78.9629 20.5937)',
      'wheelchair_accessible': wheelchairAccessible,
      if (hours != null) ...{
        'opening_time': hours.$1,
        'closing_time': hours.$2,
      },
    });
  }

  /// Accepts only `HH:mm-HH:mm` (optional whitespace around the hyphen).
  (String, String)? _parseOpeningHours(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final match = RegExp(
      r'^([01]\d|2[0-3]):([0-5]\d)\s*-\s*([01]\d|2[0-3]):([0-5]\d)$',
    ).firstMatch(value.trim());
    if (match == null) {
      throw FormatException(
        'Opening hours must use HH:mm-HH:mm format.',
        value,
      );
    }
    return (
      '${match.group(1)}:${match.group(2)}',
      '${match.group(3)}:${match.group(4)}',
    );
  }

  Future<void> deleteAttraction(String id) async {
    if (supabase == null) return;
    await supabase!.from('attractions').delete().eq('id', id);
  }

  Future<List<AdminSponsoredAdRow>> fetchAds() async {
    if (supabase == null) return [];
    try {
      final rows = await supabase!
          .from('sponsored_ads')
          .select()
          .order('created_at', ascending: false)
          .limit(60);
      return (rows as List)
          .map((r) =>
              AdminSponsoredAdRow.fromJson(Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('AdminRepository.fetchAds error: $e');
      rethrow;
    }
  }

  Future<void> createAd({
    required String title,
    required String sponsorName,
    required String placement,
    required String destinationName,
    String? imageUrl,
    String? targetUrl,
  }) async {
    if (supabase == null) return;
    await supabase!.from('sponsored_ads').insert({
      'title': title.trim(),
      'sponsor_name': sponsorName.trim(),
      'placement': placement,
      'destination_name': destinationName.trim(),
      if (imageUrl != null && imageUrl.trim().isNotEmpty)
        'image_url': imageUrl.trim(),
      if (targetUrl != null && targetUrl.trim().isNotEmpty)
        'target_url': targetUrl.trim(),
    });
  }

  Future<void> toggleAd(String adId, bool active) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_toggle_ad',
      params: {'p_ad_id': adId, 'p_active': active},
    );
  }

  Future<List<AdminSupportReportRow>> fetchSupportReports() async {
    if (supabase == null) return [];
    try {
      final rows = await supabase!
          .from('support_reports')
          .select()
          .order('created_at', ascending: false)
          .limit(60);
      return (rows as List)
          .map((r) => AdminSupportReportRow.fromJson(
              Map<String, dynamic>.from(r as Map)))
          .toList();
    } catch (e) {
      debugPrint('AdminRepository.fetchSupportReports error: $e');
      rethrow;
    }
  }

  Future<void> replySupportReport(
    String reportId,
    String status,
    String reply,
  ) async {
    if (supabase == null) return;
    await supabase!.rpc<void>(
      'admin_reply_support_report',
      params: {
        'p_report_id': reportId,
        'p_status': status,
        'p_reply': reply,
      },
    );
  }

  Future<int> bulkVerifyPendingBusinesses() async {
    if (supabase == null) return 0;
    final res = await supabase!.rpc<int>('admin_bulk_verify_pending_businesses');
    return res;
  }
}
