import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EnrolledCourse {
  final String courseId;
  final int progress;
  final String lastAccessed;

  const EnrolledCourse({
    required this.courseId,
    required this.progress,
    required this.lastAccessed,
  });

  EnrolledCourse copyWith({
    String? courseId,
    int? progress,
    String? lastAccessed,
  }) {
    return EnrolledCourse(
      courseId: courseId ?? this.courseId,
      progress: progress ?? this.progress,
      lastAccessed: lastAccessed ?? this.lastAccessed,
    );
  }
}

class EnrollmentStore extends ChangeNotifier {
  String? _currentUserId;
  bool _isLoading = false;

  final List<EnrolledCourse> _enrolled = [
    const EnrolledCourse(
      courseId: 'c1',
      progress: 68,
      lastAccessed: '2 hours ago',
    ),
    const EnrolledCourse(
      courseId: 'c4',
      progress: 42,
      lastAccessed: '1 day ago',
    ),
    const EnrolledCourse(
      courseId: 'c3',
      progress: 90,
      lastAccessed: '30 min ago',
    ),
  ];

  String? get currentUserId => _currentUserId;
  bool get isLoading => _isLoading;
  List<EnrolledCourse> get enrolled => List.unmodifiable(_enrolled);

  void setCurrentUser(String? userId) {
    if (_currentUserId == userId) return;
    _currentUserId = userId;
    notifyListeners();
  }

  bool isEnrolled(String courseId) {
    return _enrolled.any((course) => course.courseId == courseId);
  }

  EnrolledCourse? getEnrolled(String courseId) {
    for (final course in _enrolled) {
      if (course.courseId == courseId) return course;
    }
    return null;
  }

  void enrollCourse(String courseId) {
    if (isEnrolled(courseId)) return;
    _enrolled.add(
      EnrolledCourse(
        courseId: courseId,
        progress: 0,
        lastAccessed: 'just now',
      ),
    );
    notifyListeners();
    _persistEnrollment(courseId);
  }

  Future<void> _persistEnrollment(String courseId) async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      final tenantId = user?.appMetadata['tenant_id'] as String?;
      if (user == null || tenantId == null) return;
      await client.from('course_enrollments').upsert(
        {
          'tenant_id': tenantId,
          'course_id': courseId,
          'student_id': user.id,
        },
        onConflict: 'course_id,student_id',
      );
    } catch (_) {
      // Offline / unauthenticated fallback keeps local state intact.
    }
  }

  void updateProgress(String courseId, int progress) {
    final idx = _enrolled.indexWhere((c) => c.courseId == courseId);
    if (idx == -1) return;
    final clamped = progress.clamp(0, 100);
    _enrolled[idx] = _enrolled[idx].copyWith(
      progress: clamped,
      lastAccessed: 'just now',
    );
    notifyListeners();
  }

  Future<void> refreshEnrollments() async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;
      final rows = await client
          .from('course_enrollments')
          .select('course_id, enrolled_at')
          .eq('student_id', user.id);
      if (rows.isNotEmpty) {
        _enrolled
          ..clear()
          ..addAll(
            rows.map(
              (r) => EnrolledCourse(
                courseId: r['course_id'].toString(),
                progress: 0,
                lastAccessed: 'Enrolled',
              ),
            ),
          );
      }
    } catch (_) {
      // Keep fallback data when Supabase is uninitialized or offline.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}