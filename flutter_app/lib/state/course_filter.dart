import 'package:shikshahub/data/mock_data.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CourseFilter extends ChangeNotifier {
  CourseType? type; // null = all
  String category = 'All';
  String search = '';

  void setType(CourseType? t) {
    type = t;
    notifyListeners();
  }

  void setCategory(String c) {
    category = c;
    notifyListeners();
  }

  void setSearch(String s) {
    search = s;
    notifyListeners();
  }

  void reset() {
    type = null;
    category = 'All';
    search = '';
    notifyListeners();
  }

  bool get isActive => type != null || category != 'All' || search.isNotEmpty;
}