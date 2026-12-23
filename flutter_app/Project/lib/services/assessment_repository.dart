import 'package:supabase_flutter/supabase_flutter.dart';

/// Repository for Phase 4-6: Assessments, server-side grading, and progress.
class AssessmentRepository {
  AssessmentRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<Map<String, dynamic>> gradeAttempt({
    required String attemptId,
    required List<Map<String, dynamic>> answers,
    int? timeTakenSeconds,
  }) async {
    final res = await _client.functions.invoke(
      'grade-assessment',
      body: {
        'attemptId': attemptId,
        'answers': answers,
        if (timeTakenSeconds != null) 'timeTakenSeconds': timeTakenSeconds,
      },
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<List<Map<String, dynamic>>> fetchCourseProgress(
    String studentId,
  ) async {
    final res = await _client
        .from('course_progress')
        .select()
        .eq('student_id', studentId);
    return List<Map<String, dynamic>>.from(res);
  }
}
