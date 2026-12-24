import 'package:flutter/foundation.dart';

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
      // TODO: Fetch rows for _currentUserId from Supabase `enrollments` table
      // and replace `_enrolled` once wired up.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}