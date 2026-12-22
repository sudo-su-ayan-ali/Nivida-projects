import 'package:flutter/foundation.dart';
import '../data/mock_data.dart';

enum AppView {
  landing,
  studentDashboard,
  superAdmin,
  masterAdmin,
  coordinator,
}

class NavigationStore extends ChangeNotifier {
  AppView _currentView = AppView.landing;
  RoleKey _activeRole = RoleKey.student;
  String? _inspectingTenantId;
  bool _showLogin = false;

  AppView get currentView => _currentView;
  RoleKey get activeRole => _activeRole;
  String? get inspectingTenantId => _inspectingTenantId;
  bool get showLogin => _showLogin;

  void showLoginSheet() {
    if (_showLogin) return;
    _showLogin = true;
    notifyListeners();
  }

  void hideLogin() {
    if (!_showLogin) return;
    _showLogin = false;
    notifyListeners();
  }

  void setView(AppView view) {
    if (_currentView == view) return;
    _currentView = view;
    notifyListeners();
  }

  void setRole(RoleKey role) {
    final nextView = switch (role) {
      RoleKey.student => AppView.studentDashboard,
      RoleKey.coordinator => AppView.coordinator,
      RoleKey.masterAdmin => AppView.masterAdmin,
      RoleKey.superAdmin => AppView.superAdmin,
    };

    if (_activeRole == role && _currentView == nextView) return;
    _activeRole = role;
    _currentView = nextView;
    notifyListeners();
  }

  void setInspectingTenant(String? tenantId) {
    if (_inspectingTenantId == tenantId) return;
    _inspectingTenantId = tenantId;
    notifyListeners();
  }

  void goLanding() {
    if (_currentView == AppView.landing) return;
    _currentView = AppView.landing;
    notifyListeners();
  }
}