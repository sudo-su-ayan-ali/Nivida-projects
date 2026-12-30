import 'package:flutter/foundation.dart';
import '../state/enrollment_state.dart';
import '../state/navigation_state.dart';

class CourseSessionStore extends ChangeNotifier {
  final NavigationStore _navigation;
  final EnrollmentStore _enrollments;

  CourseSessionStore({
    required NavigationStore navigation,
    required EnrollmentStore enrollments,
  })  : _navigation = navigation,
        _enrollments = enrollments;

  String? _activeCourseId;
  int _activeLessonIndex = 0;
  String? _checkoutCourseId;
  String? _initial3dModelId;

  String? get activeCourseId => _activeCourseId;
  int get activeLessonIndex => _activeLessonIndex;
  String? get checkoutCourseId => _checkoutCourseId;
  String? get initial3dModelId => _initial3dModelId;

  void openCoursePlayer(String courseId, {String? model3dId}) {
    _activeCourseId = courseId;
    _activeLessonIndex = 0;
    _initial3dModelId = model3dId;
    _navigation.setView(AppView.studentDashboard);
    notifyListeners();
  }

  void clearInitial3dModel() {
    _initial3dModelId = null;
  }

  void closeCoursePlayer() {
    if (_activeCourseId == null) return;
    _activeCourseId = null;
    _initial3dModelId = null;
    notifyListeners();
  }

  void setLessonIndex(int index) {
    if (index < 0 || _activeLessonIndex == index) return;
    _activeLessonIndex = index;
    notifyListeners();
  }

  void openCheckout(String courseId) {
    if (_checkoutCourseId == courseId) return;
    _checkoutCourseId = courseId;
    notifyListeners();
  }

  void closeCheckout() {
    if (_checkoutCourseId == null) return;
    _checkoutCourseId = null;
    notifyListeners();
  }

  void completeCheckout() {
    final courseId = _checkoutCourseId;
    if (courseId == null) return;

    _enrollments.enrollCourse(courseId);
    _checkoutCourseId = null;
    _navigation.setView(AppView.studentDashboard);
    notifyListeners();
  }
}