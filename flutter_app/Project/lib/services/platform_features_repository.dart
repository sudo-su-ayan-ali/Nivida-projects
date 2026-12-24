import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository covering Phase 6-9 tables: progress, analytics, assignments,
/// live workshops, notifications, SaaS plans/subscriptions, and adaptive AI.
class PlatformFeaturesRepository {
  PlatformFeaturesRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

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
        .select()
        .order('scheduled_at', ascending: true);
    return List<Map<String, dynamic>>.from(res);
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
