import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository covering Phase 6-9 tables: progress, analytics, assignments,
/// live workshops, notifications, SaaS plans/subscriptions, and adaptive AI.
class PlatformFeaturesRepository {
  PlatformFeaturesRepository({SupabaseClient? client})
      : _overrideClient = client;

  final SupabaseClient? _overrideClient;
  SupabaseClient get _client => _overrideClient ?? Supabase.instance.client;

  Future<void> logAnalyticsEvent({
    required String tenantId,
    required String eventName,
    Map<String, dynamic> metadata = const {},
  }) async {
    await _client.from('analytics_events').insert({
      'tenant_id': tenantId,
      'user_id': _client.auth.currentUser?.id,
      'event_name': eventName,
      'metadata': metadata,
    });
  }

  Future<List<Map<String, dynamic>>> fetchAssignments() async {
    final res = await _client
        .from('assignments')
        .select()
        .order('due_at', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> submitAssignment({
    required String tenantId,
    required String assignmentId,
    required String studentId,
    String? submissionUrl,
    String? notes,
  }) async {
    await _client.from('assignment_submissions').upsert(
      {
        'tenant_id': tenantId,
        'assignment_id': assignmentId,
        'student_id': studentId,
        'submission_url': submissionUrl,
        'notes': notes,
      },
      onConflict: 'assignment_id,student_id',
    );
  }

  Future<List<Map<String, dynamic>>> fetchLiveWorkshops() async {
    final res = await _client
        .from('live_workshops')
        .select(
          'id, tenant_id, course_id, course_code, title, description, host_id, status, price_inr, scheduled_at, duration_minutes, created_at',
        )
        .order('scheduled_at', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> publishLiveWorkshop({
    required String title,
    required String duration,
    required bool isLive,
    String courseCode = 'c1',
    int priceInr = 1999,
  }) async {
    try {
      await _client.functions.invoke(
        'start-live-workshop',
        body: {
          'title': title,
          'duration': duration,
          'course_code': courseCode,
          'price_inr': priceInr,
          'action': isLive ? 'start' : 'end',
        },
      );
    } catch (_) {
      // Offline/test fallback keeps local liveWorkshops state working.
    }
  }

  /// Backend-enforced gate for entering a live workshop.
  /// Returns `allowed: true` only when the backend verifies a paid record
  /// in `public.verified_payments` (or the caller is staff).
  Future<({bool allowed, bool paymentRequired, String? meetingUrl, String? error})>
      joinLiveWorkshop({
    String? workshopId,
    required String title,
    required String courseCode,
  }) async {
    try {
      final res = await _client.functions.invoke(
        'join-live-workshop',
        body: {
          if (workshopId != null) 'workshop_id': workshopId,
          'title': title,
          'course_code': courseCode,
        },
      );
      final data = res.data is Map<String, dynamic>
          ? res.data as Map<String, dynamic>
          : <String, dynamic>{};
      final allowed = data['allowed'] == true;
      return (
        allowed: allowed,
        paymentRequired: data['payment_required'] == true,
        meetingUrl: data['meeting_url'] as String?,
        error: data['error'] as String?,
      );
    } on FunctionException catch (e) {
      final details = e.details is Map ? e.details as Map : <dynamic, dynamic>{};
      final paymentRequired =
          e.status == 403 || details['payment_required'] == true;
      return (
        allowed: false,
        paymentRequired: paymentRequired,
        meetingUrl: null,
        error: details['error']?.toString() ?? e.reasonPhrase ?? 'Access denied',
      );
    } catch (e) {
      return (
        allowed: false,
        paymentRequired: false,
        meetingUrl: null,
        error: e.toString(),
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchNotifications(String userId) async {
    final res = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<void> markNotificationRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  Future<List<Map<String, dynamic>>> fetchSubscriptionPlans() async {
    final res = await _client
        .from('subscription_plans')
        .select()
        .eq('is_active', true)
        .order('monthly_price_cents', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<Map<String, dynamic>?> fetchAdaptiveProfile(String studentId) async {
    final res = await _client
        .from('adaptive_learning_profiles')
        .select()
        .eq('student_id', studentId)
        .maybeSingle();
    return res == null ? null : Map<String, dynamic>.from(res);
  }
}
