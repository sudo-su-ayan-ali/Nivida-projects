import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshahub/services/persistence_repository.dart';

class EnrolledCourse {
  final String courseId;
  final int progress;
  final String lastAccessed;
  final List<int> completedLessons;
  final int lastLessonIndex;

  const EnrolledCourse({
    required this.courseId,
    required this.progress,
    required this.lastAccessed,
    this.completedLessons = const [],
    this.lastLessonIndex = 0,
  });

  EnrolledCourse copyWith({
    String? courseId,
    int? progress,
    String? lastAccessed,
    List<int>? completedLessons,
    int? lastLessonIndex,
  }) {
    return EnrolledCourse(
      courseId: courseId ?? this.courseId,
      progress: progress ?? this.progress,
      lastAccessed: lastAccessed ?? this.lastAccessed,
      completedLessons: completedLessons ?? this.completedLessons,
      lastLessonIndex: lastLessonIndex ?? this.lastLessonIndex,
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
      final tenantId = (user?.appMetadata['tenant_id'] as String?) ??
          'a9e8454f-ac6d-485b-9957-96edb0d2cfd4';
      if (user == null) return;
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

  void updateProgress(
    String courseId,
    int progress, {
    int? lastLessonIndex,
    int? completedLessonIndex,
  }) {
    final idx = _enrolled.indexWhere((c) => c.courseId == courseId);
    if (idx == -1) return;
    final current = _enrolled[idx];
    final clamped = progress.clamp(current.progress > progress ? current.progress : 0, 100);
    final updatedLessons = List<int>.from(current.completedLessons);
    if (completedLessonIndex != null && !updatedLessons.contains(completedLessonIndex)) {
      updatedLessons.add(completedLessonIndex);
    }
    final nextLessonIdx = lastLessonIndex ?? current.lastLessonIndex;
    _enrolled[idx] = current.copyWith(
      progress: clamped,
      lastAccessed: 'just now',
      completedLessons: updatedLessons,
      lastLessonIndex: nextLessonIdx,
    );
    notifyListeners();
    PersistenceRepository().saveStudentProgress(
      courseCode: courseId,
      progressPct: clamped,
      completedLessons: updatedLessons,
      lastLessonIndex: nextLessonIdx,
    );
  }

  Future<void> refreshEnrollments() async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;

      final paymentRows = await client
          .from('verified_payments')
          .select('course_code, created_at')
          .eq('user_id', user.id)
          .eq('status', 'verified');

      final savedProgress = await PersistenceRepository().fetchMyStudentProgress();
      final seenCodes = <String>{};

      // For authenticated sessions, strictly reflect verified backend payments
      // (clearing any placeholder mock enrollments) with persisted progress.
      _enrolled
        ..clear()
        ..addAll(
          paymentRows.where((r) => seenCodes.add(r['course_code'].toString())).map(
            (r) {
              final code = r['course_code'].toString();
              final saved = savedProgress[code];
              return EnrolledCourse(
                courseId: code,
                progress: saved?.progressPct ?? 0,
                lastAccessed: saved != null ? '${saved.progressPct}% saved' : 'Paid & Enrolled',
                completedLessons: saved?.completedLessons ?? const [],
                lastLessonIndex: saved?.lastLessonIndex ?? 0,
              );
            },
          ),
        );
    } catch (_) {
      // Keep fallback data when Supabase is uninitialized or offline.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}