import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository for Phase 3 LMS entities (courses, modules, lessons,
/// animations, scenes, checkpoints, enrollments, and learning sessions).
class LmsRepository {
  LmsRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> fetchCourses() async {
    final res = await _client
        .from('courses')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchModules(String courseId) async {
    final res = await _client
        .from('modules')
        .select()
        .eq('course_id', courseId)
        .order('sort_order', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchLessons(String moduleId) async {
    final res = await _client
        .from('lessons')
        .select()
        .eq('module_id', moduleId)
        .order('sort_order', ascending: true);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<List<Map<String, dynamic>>> fetchAnimations(String lessonId) async {
    final res = await _client
        .from('animations')
        .select('*, scenes(*), checkpoints(*), animation_configurations(*)')
        .eq('lesson_id', lessonId);
    return List<Map<String, dynamic>>.from(res);
  }

  Future<Map<String, dynamic>> startLearningSession({
    required String tenantId,
    required String studentId,
    required String lessonId,
  }) async {
    final res = await _client
        .from('learning_sessions')
        .insert({
          'tenant_id': tenantId,
          'student_id': studentId,
          'lesson_id': lessonId,
          'status': 'active',
        })
        .select()
        .single();
    return Map<String, dynamic>.from(res);
  }

  Future<void> logLearningEvent({
    required String tenantId,
    required String sessionId,
    required String studentId,
    required String eventType,
    Map<String, dynamic> payload = const {},
  }) async {
    await _client.from('learning_events').insert({
      'tenant_id': tenantId,
      'session_id': sessionId,
      'student_id': studentId,
      'event_type': eventType,
      'payload': payload,
    });
  }
}
