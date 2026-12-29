import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Listens to Supabase Realtime Postgres changes so dashboards and stores
/// automatically refresh whenever backend data changes.
class RealtimeSyncService extends ChangeNotifier {
  RealtimeChannel? _channel;
  int _revision = 0;
  String? _lastUpdatedTable;
  DateTime? _lastUpdatedAt;

  int get revision => _revision;
  String? get lastUpdatedTable => _lastUpdatedTable;
  DateTime? get lastUpdatedAt => _lastUpdatedAt;

  void start({VoidCallback? onEnrollmentChange}) {
    if (_channel != null) return;
    try {
      final client = Supabase.instance.client;
      final channel = client.channel('vrlearners-live-sync');

      void handleChange(String table, PostgresChangePayload payload) {
        _revision++;
        _lastUpdatedTable = table;
        _lastUpdatedAt = DateTime.now();
        if (table == 'course_enrollments' || table == 'verified_payments') {
          onEnrollmentChange?.call();
        }
        notifyListeners();
      }

      for (final table in const [
        'courses',
        'platform_courses',
        'course_materials',
        'ai_animated_models',
        'student_course_progress',
        'test_series_items',
        'coordinator_records',
        'admin_operations_queue',
        'tenant_settings',
        'coordinator_help_messages',
        'course_enrollments',
        'verified_payments',
        'live_workshops',
        'notifications',
        'organization_requests',
        'assignments',
        'student_progress',
      ]) {
        channel.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          callback: (payload) => handleChange(table, payload),
        );
      }

      channel.subscribe();
      _channel = channel;
    } catch (_) {
      // Safe no-op in offline or headless test environments.
    }
  }

  void stop() {
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        Supabase.instance.client.removeChannel(ch);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
