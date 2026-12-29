import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/models/ai_3d_model.dart';

/// Unified persistence & synchronization layer across Student, Coordinator,
/// Admin, and Master Admin dashboards, including external Google Drive links.
class PersistenceRepository {
  PersistenceRepository({SupabaseClient? client}) : _explicitClient = client;

  final SupabaseClient? _explicitClient;
  static const _fallbackTenantId = 'a9e8454f-ac6d-485b-9957-96edb0d2cfd4';
  static final Set<String> pausedCourseIds = {};
  static final Map<String, List<Ai3dModel>> course3dModels = {};

  SupabaseClient? get _clientOrNull {
    if (_explicitClient != null) return _explicitClient;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Normalizes a Google Drive link or web URL into a downloadable/viewable HTTPS URL.
  static String? normalizeResourceUrl(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('drive.google.com') ||
        trimmed.startsWith('docs.google.com')) {
      return 'https://$trimmed';
    }
    return null;
  }

  /// Converts standard Google Drive `/file/d/<id>/view` links into direct download
  /// links while preserving folder/doc links cleanly.
  static String toDriveDirectDownloadUrl(String url) {
    final fileMatch = RegExp(
      r'drive\.google\.com/file/d/([^/?#]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (fileMatch != null) {
      final fileId = fileMatch.group(1);
      if (fileId != null && fileId.isNotEmpty) {
        return 'https://drive.google.com/uc?export=download&id=$fileId';
      }
    }
    final openMatch = RegExp(
      r'drive\.google\.com/open\?id=([^&#]+)',
      caseSensitive: false,
    ).firstMatch(url);
    if (openMatch != null) {
      final fileId = openMatch.group(1);
      if (fileId != null && fileId.isNotEmpty) {
        return 'https://drive.google.com/uc?export=download&id=$fileId';
      }
    }
    return url;
  }

  static bool isGoogleDriveUrl(String? url) {
    if (url == null) return false;
    final lower = url.toLowerCase();
    return lower.contains('drive.google.com') ||
        lower.contains('docs.google.com');
  }

  Future<String> _resolveTenantId(SupabaseClient client) async {
    final user = client.auth.currentUser;
    final metaTenant = user?.appMetadata['tenant_id'] as String?;
    if (metaTenant != null && metaTenant.isNotEmpty) return metaTenant;
    if (user != null) {
      try {
        final row = await client
            .from('users')
            .select('tenant_id')
            .eq('id', user.id)
            .maybeSingle();
        final t = row?['tenant_id']?.toString();
        if (t != null && t.isNotEmpty) return t;
      } catch (_) {}
    }
    try {
      final row = await client.from('tenants').select('id').limit(1).maybeSingle();
      final t = row?['id']?.toString();
      if (t != null && t.isNotEmpty) return t;
    } catch (_) {}
    return _fallbackTenantId;
  }

  String _courseCodeForTitle(String title, [String? explicitCode]) {
    if (explicitCode != null && explicitCode.isNotEmpty) return explicitCode;
    final lower = title.toLowerCase();
    if (lower.contains('mechanics') || lower.contains('physics')) return 'c1';
    if (lower.contains('chemistry') || lower.contains('optics')) return 'c2';
    if (lower.contains('biology')) return 'c3';
    if (lower.contains('algebra') || lower.contains('math')) return 'c4';
    for (final c in courses) {
      if (c.title.toLowerCase() == lower) return c.id;
    }
    return 'c1';
  }

  // ===========================================================================
  // 1. PLATFORM COURSES (Master Admin, Coordinator, Admin, Student)
  // ===========================================================================

  Future<bool> syncPlatformCourses() async {
    final client = _clientOrNull;
    if (client == null) return false;
    try {
      final rows = await client
          .from('platform_courses')
          .select()
          .order('updated_at', ascending: false);
      if (rows.isEmpty) return false;

      final loaded = <Course>[];
      pausedCourseIds.clear();
      for (final r in rows) {
        final isPaused = r['is_paused'] == true;
        final id = r['id'].toString();
        if (isPaused) pausedCourseIds.add(id);

        final typeStr = (r['course_type'] ?? 'standard').toString();
        final type = switch (typeStr) {
          'animation' => CourseType.animation,
          'live' => CourseType.live,
          _ => CourseType.standard,
        };
        final levelStr = (r['level'] ?? 'intermediate').toString();
        final level = switch (levelStr) {
          'beginner' => CourseLevel.beginner,
          'advanced' => CourseLevel.advanced,
          _ => CourseLevel.intermediate,
        };
        final rawGrad = r['gradient'];
        final grad = rawGrad is List && rawGrad.length >= 2
            ? [
                (rawGrad[0] as num).toInt(),
                (rawGrad[1] as num).toInt(),
              ]
            : [0xFF6366F1, 0xFF4F46E5];
        final rawTags = r['tags'];
        final tagList = rawTags is List
            ? rawTags.map((e) => e.toString()).toList()
            : <String>['Interactive'];
        final rawSyllabus = r['syllabus'];
        final syllabusList = rawSyllabus is List
            ? rawSyllabus
                .whereType<Map>()
                .map(
                  (m) => SyllabusModule(
                    title: (m['title'] ?? 'Module').toString(),
                    lessons: (m['lessons'] as num?)?.toInt() ?? 4,
                    preview: m['preview'] == true,
                  ),
                )
                .toList()
            : <SyllabusModule>[];

        loaded.add(
          Course(
            id: id,
            title: (r['title'] ?? 'Untitled Course').toString(),
            subtitle: (r['subtitle'] ?? '').toString(),
            type: type,
            level: level,
            category: (r['category'] ?? 'General').toString(),
            org: (r['org'] ?? 'VRLearners Academy').toString(),
            instructor: (r['instructor'] ?? 'Faculty').toString(),
            rating: (r['rating'] as num?)?.toDouble() ?? 4.8,
            students: (r['students'] as num?)?.toInt() ?? 0,
            duration: (r['duration'] ?? '8 weeks').toString(),
            lessons: (r['lessons'] as num?)?.toInt() ?? 12,
            price: (r['price_inr'] as num?)?.toInt() ?? 1999,
            originalPrice: (r['original_price_inr'] as num?)?.toInt(),
            tags: tagList,
            gradient: grad,
            emoji: (r['emoji'] ?? '📚').toString(),
            syllabus: syllabusList,
            isPaused: isPaused,
          ),
        );
      }

      if (loaded.isNotEmpty) {
        courses
          ..clear()
          ..addAll(loaded);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _ensureDefaultCoursesSeeded(SupabaseClient client) async {
    final existing = await client.from('platform_courses').select('id').limit(1);
    if (existing.isNotEmpty) return;
    final tenantId = await _resolveTenantId(client);
    final userId = client.auth.currentUser?.id;
    for (final c in courses) {
      await client.from('platform_courses').upsert({
        'id': c.id,
        'tenant_id': tenantId,
        'title': c.title,
        'subtitle': c.subtitle,
        'course_type': c.type.name,
        'level': c.level.name,
        'category': c.category,
        'org': c.org,
        'instructor': c.instructor,
        'rating': c.rating,
        'students': c.students,
        'duration': c.duration,
        'lessons': c.lessons,
        'price_inr': c.price,
        'original_price_inr': c.originalPrice,
        'emoji': c.emoji,
        'tags': c.tags,
        'gradient': c.gradient,
        'syllabus': c.syllabus
            .map((s) => {
                  'title': s.title,
                  'lessons': s.lessons,
                  'preview': s.preview,
                })
            .toList(),
        'is_paused': c.isPaused,
        'updated_by': userId,
      });
    }
  }

  Future<void> upsertPlatformCourse(Course c) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      await _ensureDefaultCoursesSeeded(client);
      final tenantId = await _resolveTenantId(client);
      await client.from('platform_courses').upsert({
        'id': c.id,
        'tenant_id': tenantId,
        'title': c.title,
        'subtitle': c.subtitle,
        'course_type': c.type.name,
        'level': c.level.name,
        'category': c.category,
        'org': c.org,
        'instructor': c.instructor,
        'rating': c.rating,
        'students': c.students,
        'duration': c.duration,
        'lessons': c.lessons,
        'price_inr': c.price,
        'original_price_inr': c.originalPrice,
        'emoji': c.emoji,
        'tags': c.tags,
        'gradient': c.gradient,
        'syllabus': c.syllabus
            .map((s) => {
                  'title': s.title,
                  'lessons': s.lessons,
                  'preview': s.preview,
                })
            .toList(),
        'is_paused': c.isPaused,
        'updated_by': client.auth.currentUser?.id,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<void> deletePlatformCourse(String courseId) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      await _ensureDefaultCoursesSeeded(client);
      await client.from('platform_courses').delete().eq('id', courseId);
    } catch (_) {}
  }

  Future<void> setCoursePaused(String courseId, bool paused) async {
    if (paused) {
      pausedCourseIds.add(courseId);
    } else {
      pausedCourseIds.remove(courseId);
    }
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      await _ensureDefaultCoursesSeeded(client);
      await client
          .from('platform_courses')
          .update({'is_paused': paused, 'updated_at': DateTime.now().toIso8601String()})
          .eq('id', courseId);
    } catch (_) {}
  }

  // ===========================================================================
  // 2. COURSE MATERIALS & GOOGLE DRIVE LINKS (Coordinator <-> Student)
  // ===========================================================================

  Future<List<CourseMaterial>> fetchCourseMaterials({String? courseCode}) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return [];
    try {
      var query = client.from('course_materials').select();
      if (courseCode != null && courseCode.isNotEmpty) {
        query = query.eq('course_code', courseCode);
      }
      final rows = await query.order('created_at', ascending: false);
      return rows
          .map<CourseMaterial>(
            (r) => CourseMaterial(
              id: r['id'].toString(),
              title: (r['title'] ?? 'Resource').toString(),
              type: (r['material_type'] ?? 'pdf').toString(),
              size: (r['file_size'] ?? 'Google Drive').toString(),
              uploadedOn:
                  (r['created_at']?.toString().split('T').first) ?? 'Today',
              downloads: (r['downloads'] as num?)?.toInt() ?? 0,
              externalUrl: r['external_url']?.toString(),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> syncAssignedCourseMaterials() async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final rows = await client
          .from('course_materials')
          .select()
          .order('created_at', ascending: false);
      if (rows.isEmpty) return;

      final byCourseCode = <String, List<CourseMaterial>>{};
      for (final r in rows) {
        final code = (r['course_code'] ?? 'c1').toString();
        byCourseCode.putIfAbsent(code, () => []).add(
              CourseMaterial(
                id: r['id'].toString(),
                title: (r['title'] ?? 'Resource').toString(),
                type: (r['material_type'] ?? 'pdf').toString(),
                size: (r['file_size'] ?? 'Google Drive').toString(),
                uploadedOn:
                    (r['created_at']?.toString().split('T').first) ?? 'Today',
                downloads: (r['downloads'] as num?)?.toInt() ?? 0,
                externalUrl: r['external_url']?.toString(),
              ),
            );
      }

      for (var i = 0; i < assignedCourses.length; i++) {
        final ac = assignedCourses[i];
        final mappedCode = _courseCodeForTitle(ac.title);
        final remoteMats = [
          ...?byCourseCode[ac.id],
          ...?byCourseCode[mappedCode],
        ];
        if (remoteMats.isEmpty) continue;

        final existingIds = remoteMats.map((m) => m.id).toSet();
        final merged = [
          ...remoteMats,
          ...ac.materials.where((m) => !existingIds.contains(m.id)),
        ];
        assignedCourses[i] = AssignedCourse(
          id: ac.id,
          title: ac.title,
          category: ac.category,
          videoCount: ac.videoCount,
          totalVideos: ac.totalVideos,
          studentsCount: ac.studentsCount,
          activeStudents: ac.activeStudents,
          avgProgress: ac.avgProgress,
          testSeriesCount: ac.testSeriesCount,
          materials: merged,
          students: ac.students,
          testSeries: ac.testSeries,
          emoji: ac.emoji,
        );
      }
    } catch (_) {}
  }

  Future<void> saveCourseMaterial({
    required String courseIdOrTitle,
    required String courseTitle,
    required CourseMaterial material,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      final courseCode = _courseCodeForTitle(courseTitle);
      final cleanUrl = normalizeResourceUrl(material.externalUrl);
      await client.from('course_materials').upsert({
        'id': material.id,
        'tenant_id': tenantId,
        'course_code': courseCode,
        'course_title': courseTitle,
        'title': material.title,
        'material_type': material.type,
        'external_url': cleanUrl,
        'file_size': material.size,
        'downloads': material.downloads,
        'uploaded_by': client.auth.currentUser?.id,
      });
      await client.rpc('notify_course_students', params: {
        'p_course_code': courseCode,
        'p_title': 'New ${material.type.toUpperCase()} added: $courseTitle',
        'p_body': cleanUrl != null
            ? '${material.title} is ready on Google Drive. Open course resources to view or download.'
            : '${material.title} (${material.size}) was uploaded.',
      });
    } catch (_) {}
  }

  Future<void> recordMaterialDownload(String materialId) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      await client.rpc('increment_material_download', params: {
        'p_material_id': materialId,
      });
    } catch (_) {}
  }

  // ===========================================================================
  // 3. STUDENT COURSE PROGRESS (Persistent across logins & devices)
  // ===========================================================================

  Future<void> saveStudentProgress({
    required String courseCode,
    required int progressPct,
    List<int>? completedLessons,
    int? lastLessonIndex,
  }) async {
    final client = _clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      final name = (user.userMetadata?['full_name'] as String?) ??
          user.email?.split('@').first ??
          'Student';
      await client.from('student_course_progress').upsert(
        {
          'tenant_id': tenantId,
          'user_id': user.id,
          'user_email': user.email,
          'user_name': name,
          'course_code': courseCode,
          'progress_pct': progressPct.clamp(0, 100),
          if (completedLessons != null) 'completed_lessons': completedLessons,
          if (lastLessonIndex != null) 'last_lesson_index': lastLessonIndex,
          'last_accessed_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'user_id,course_code',
      );
    } catch (_) {}
  }

  Future<Map<String, ({int progressPct, List<int> completedLessons, int lastLessonIndex})>>
      fetchMyStudentProgress() async {
    final client = _clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return {};
    try {
      final rows = await client
          .from('student_course_progress')
          .select()
          .eq('user_id', user.id);
      final out = <String, ({int progressPct, List<int> completedLessons, int lastLessonIndex})>{};
      for (final r in rows) {
        final code = r['course_code'].toString();
        final rawLessons = r['completed_lessons'];
        final lessonsList = rawLessons is List
            ? rawLessons.map((e) => (e as num).toInt()).toList()
            : <int>[];
        out[code] = (
          progressPct: (r['progress_pct'] as num?)?.toInt() ?? 0,
          completedLessons: lessonsList,
          lastLessonIndex: (r['last_lesson_index'] as num?)?.toInt() ?? 0,
        );
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<List<({StudentProgress student, String courseTitle, String courseCode})>>
      fetchEnrolledStudentProgressForStaff() async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return [];
    try {
      final rows = await client
          .from('student_course_progress')
          .select()
          .order('last_accessed_at', ascending: false);
      return rows.map((r) {
        final name = (r['user_name'] ?? r['user_email'] ?? 'Student').toString();
        final parts = name.trim().split(RegExp(r'\s+'));
        final avatar = parts.length >= 2
            ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
            : name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
        final pct = (r['progress_pct'] as num?)?.toInt() ?? 0;
        final code = (r['course_code'] ?? 'c1').toString();
        final course = findCourse(code);
        return (
          student: StudentProgress(
            id: r['user_id'].toString(),
            name: name,
            avatar: avatar,
            progress: pct,
            testsCompleted: (r['completed_lessons'] is List)
                ? (r['completed_lessons'] as List).length
                : 0,
            avgScore: pct > 0 ? (60 + (pct * 0.35)).round().clamp(0, 100) : 75,
            lastActive:
                (r['last_accessed_at']?.toString().split('T').first) ?? 'Today',
            status: pct < 35 ? 'At Risk' : 'Active',
          ),
          courseTitle: course?.title ?? code,
          courseCode: code,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  // ===========================================================================
  // 4. TEST SERIES & SCHEDULED WORKSHOPS (Coordinator -> Students)
  // ===========================================================================

  Future<void> upsertTestSeries({
    required String courseTitle,
    required TestSeriesInfo item,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      final courseCode = _courseCodeForTitle(courseTitle);
      final mins =
          int.tryParse(item.duration.replaceAll(RegExp(r'[^0-9]'), '')) ?? 45;
      await client.from('test_series_items').upsert({
        'id': item.id,
        'tenant_id': tenantId,
        'course_code': courseCode,
        'title': item.title,
        'questions_count': item.questions,
        'duration_minutes': mins,
        'scheduled_label': item.scheduledOn,
        'status': item.status,
        'resource_url': normalizeResourceUrl(item.resourceUrl),
        'created_by': client.auth.currentUser?.id,
      });
    } catch (_) {}
  }

  Future<void> syncAssignedTestSeries() async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final rows = await client
          .from('test_series_items')
          .select()
          .order('created_at', ascending: false);
      if (rows.isEmpty) return;

      final byCourse = <String, List<TestSeriesInfo>>{};
      for (final r in rows) {
        final code = (r['course_code'] ?? 'c1').toString();
        byCourse.putIfAbsent(code, () => []).add(
              TestSeriesInfo(
                id: r['id'].toString(),
                title: (r['title'] ?? 'Test Series').toString(),
                questions: (r['questions_count'] as num?)?.toInt() ?? 25,
                duration: '${(r['duration_minutes'] as num?)?.toInt() ?? 45} min',
                scheduledOn:
                    (r['scheduled_label'] ?? 'Upcoming').toString(),
                attempts: 0,
                status: (r['status'] ?? 'upcoming').toString(),
                avgScore: 0,
                resourceUrl: r['resource_url']?.toString(),
              ),
            );
      }

      for (var i = 0; i < assignedCourses.length; i++) {
        final ac = assignedCourses[i];
        final code = _courseCodeForTitle(ac.title);
        final remote = [...?byCourse[ac.id], ...?byCourse[code]];
        if (remote.isEmpty) continue;
        final existingIds = remote.map((t) => t.id).toSet();
        assignedCourses[i] = AssignedCourse(
          id: ac.id,
          title: ac.title,
          category: ac.category,
          videoCount: ac.videoCount,
          totalVideos: ac.totalVideos,
          studentsCount: ac.studentsCount,
          activeStudents: ac.activeStudents,
          avgProgress: ac.avgProgress,
          testSeriesCount: remote.length +
              ac.testSeries.where((t) => !existingIds.contains(t.id)).length,
          materials: ac.materials,
          students: ac.students,
          testSeries: [
            ...remote,
            ...ac.testSeries.where((t) => !existingIds.contains(t.id)),
          ],
          emoji: ac.emoji,
        );
      }
    } catch (_) {}
  }

  Future<void> upsertScheduledWorkshop(LiveWorkshop w) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      final courseCode = _courseCodeForTitle(w.title);
      final mins =
          int.tryParse(w.duration.replaceAll(RegExp(r'[^0-9]'), '')) ?? 60;
      final existing = await client
          .from('live_workshops')
          .select('id')
          .eq('title', w.title)
          .limit(1)
          .maybeSingle();
      if (existing != null) {
        await client.from('live_workshops').update({
          'description': '${w.scheduledOn} · ${w.duration}',
          'status': w.status,
          'duration_minutes': mins,
          'course_code': courseCode,
        }).eq('id', existing['id']);
      } else {
        await client.from('live_workshops').insert({
          'tenant_id': tenantId,
          'title': w.title,
          'description': '${w.scheduledOn} · ${w.duration}',
          'course_code': courseCode,
          'host_id': client.auth.currentUser?.id,
          'status': w.status,
          'price_inr': findCourse(courseCode)?.price ?? 1999,
          'duration_minutes': mins,
          'scheduled_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (_) {}
  }

  // ===========================================================================
  // 5. COORDINATOR RECORDS, ADMIN OPERATIONS QUEUE & SETTINGS
  // ===========================================================================

  Future<bool> syncCoordinatorRecords() async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return false;
    try {
      final rows = await client
          .from('coordinator_records')
          .select()
          .order('updated_at', ascending: false);
      if (rows.isEmpty) return false;

      final byId = <String, Coordinator>{};
      for (final r in rows) {
        final rawCourses = r['course_names'];
        final names = rawCourses is List
            ? rawCourses.map((e) => e.toString()).toList()
            : <String>[];
        byId[r['id'].toString()] = Coordinator(
          id: r['id'].toString(),
          name: (r['name'] ?? 'Coordinator').toString(),
          email: (r['email'] ?? '').toString(),
          phone: (r['phone'] ?? '').toString(),
          avatar: (r['avatar'] ?? 'C').toString(),
          coursesCount: (r['courses_count'] as num?)?.toInt() ?? names.length,
          studentsCount: (r['students_count'] as num?)?.toInt() ?? 0,
          revenueFromCourses: (r['revenue'] as num?)?.toInt() ?? 0,
          status: (r['status'] ?? 'Active').toString(),
          payoutStatus: (r['payout_status'] ?? 'Pending').toString(),
          salaryAmount: (r['salary_amount'] as num?)?.toInt() ?? 0,
          leavesTaken: (r['leaves_taken'] as num?)?.toInt() ?? 0,
          leavesTotal: (r['leaves_total'] as num?)?.toInt() ?? 12,
          courseNames: names,
          joinedOn: (r['joined_on'] ?? '').toString(),
        );
      }
      for (var i = 0; i < coordinators.length; i++) {
        final updated = byId.remove(coordinators[i].id);
        if (updated != null) {
          coordinators[i] = updated;
        }
      }
      coordinators.insertAll(0, byId.values);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> upsertCoordinatorRecord(Coordinator c) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      await client.from('coordinator_records').upsert({
        'id': c.id,
        'tenant_id': tenantId,
        'name': c.name,
        'email': c.email,
        'phone': c.phone,
        'avatar': c.avatar,
        'courses_count': c.coursesCount,
        'students_count': c.studentsCount,
        'revenue': c.revenueFromCourses,
        'status': c.status,
        'payout_status': c.payoutStatus,
        'salary_amount': c.salaryAmount,
        'leaves_taken': c.leavesTaken,
        'leaves_total': c.leavesTotal,
        'course_names': c.courseNames,
        'joined_on': c.joinedOn,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<List<({String id, String title, String detail, String status})>>
      fetchAdminOperationsQueue() async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return [];
    try {
      final rows = await client
          .from('admin_operations_queue')
          .select()
          .order('updated_at', ascending: false);
      return rows
          .map(
            (r) => (
              id: r['id'].toString(),
              title: (r['title'] ?? '').toString(),
              detail: (r['detail'] ?? '').toString(),
              status: (r['status'] ?? 'Pending').toString(),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> upsertAdminOperationItem({
    required String id,
    required String title,
    required String detail,
    required String status,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      await client.from('admin_operations_queue').upsert({
        'id': id,
        'tenant_id': tenantId,
        'title': title,
        'detail': detail,
        'status': status,
        'updated_by': client.auth.currentUser?.id,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> fetchTenantSettings() async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return null;
    try {
      final tenantId = await _resolveTenantId(client);
      final row = await client
          .from('tenant_settings')
          .select()
          .eq('tenant_id', tenantId)
          .maybeSingle();
      return row == null ? null : Map<String, dynamic>.from(row);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTenantSettings({
    required String orgName,
    required String ownerEmail,
    required String phone,
    required String plan,
    required bool emailNotifications,
    required bool smsAlerts,
    required bool bhashiniTranslation,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      await client.from('tenant_settings').upsert({
        'tenant_id': tenantId,
        'org_name': orgName,
        'owner_email': ownerEmail,
        'phone': phone,
        'plan': plan,
        'email_notifications': emailNotifications,
        'sms_alerts': smsAlerts,
        'bhashini_translation': bhashiniTranslation,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  Future<List<({String sender, String text, bool isSupport})>>
      fetchCoordinatorHelpMessages() async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return [];
    try {
      final rows = await client
          .from('coordinator_help_messages')
          .select()
          .order('created_at', ascending: true);
      return rows
          .map(
            (r) => (
              sender: (r['sender_name'] ?? 'Coordinator').toString(),
              text: (r['message'] ?? '').toString(),
              isSupport: r['is_support'] == true,
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> sendCoordinatorHelpMessage(String message) async {
    final client = _clientOrNull;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      final name = (user.userMetadata?['full_name'] as String?) ??
          user.email ??
          'Coordinator';
      await client.from('coordinator_help_messages').insert({
        'tenant_id': tenantId,
        'user_id': user.id,
        'sender_name': name,
        'message': message,
        'is_support': false,
      });
    } catch (_) {}
  }

  Future<void> sendStudentReminder({
    required String courseTitle,
    required String studentName,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final code = _courseCodeForTitle(courseTitle);
      await client.rpc('notify_course_students', params: {
        'p_course_code': code,
        'p_title': 'Study Reminder: $courseTitle',
        'p_body':
            'Your coordinator sent a progress check-in for $courseTitle. Keep up your streak!',
      });
    } catch (_) {}
  }

  // ===========================================================================
  // 6. AI 3D INTERACTIVE MODELS (Coordinator Prompt -> Student 3D Player)
  // ===========================================================================

  /// Calls the `ai-animation-engine` Edge Function (Gemini) when signed in,
  /// falling back to smart topic-aware 3D templates when offline or in tests.
  Future<Ai3dModel> generateAi3dModel({
    required String courseIdOrTitle,
    required String courseTitle,
    required String category,
    required String prompt,
  }) async {
    final code = _courseCodeForTitle(courseTitle, courseIdOrTitle.startsWith('c') ? courseIdOrTitle : null);
    final id = 'ai3d-${DateTime.now().millisecondsSinceEpoch}';
    final client = _clientOrNull;

    if (client != null && client.auth.currentSession != null) {
      try {
        final res = await client.functions.invoke(
          'ai-animation-engine',
          body: {
            'prompt': prompt,
            'courseCode': code,
            'courseTitle': courseTitle,
            'category': category,
          },
        );
        final data = res.data;
        if (data is Map && data['scene'] is Map) {
          return Ai3dModel.fromSceneJson(
            id: id,
            courseCode: code,
            prompt: prompt,
            sceneJson: Map<String, dynamic>.from(data['scene'] as Map),
            source: (data['source'] ?? 'ai_generated').toString(),
          );
        }
      } catch (_) {
        // Fall back to smart topic-aware 3D template below.
      }
    }

    return Ai3dModel.fromPrompt(
      id: id,
      courseCode: code,
      prompt: prompt,
    );
  }

  Future<void> saveAi3dModel({
    required String courseTitle,
    required Ai3dModel model,
  }) async {
    final code = _courseCodeForTitle(courseTitle, model.courseCode);
    final normalized = Ai3dModel(
      id: model.id,
      courseCode: code,
      title: model.title,
      topic: model.topic,
      prompt: model.prompt,
      summary: model.summary,
      preset: model.preset,
      primaryParamLabel: model.primaryParamLabel,
      primaryParamMin: model.primaryParamMin,
      primaryParamMax: model.primaryParamMax,
      primaryParamDefault: model.primaryParamDefault,
      secondaryParamLabel: model.secondaryParamLabel,
      secondaryParamMin: model.secondaryParamMin,
      secondaryParamMax: model.secondaryParamMax,
      secondaryParamDefault: model.secondaryParamDefault,
      formula: model.formula,
      objects: model.objects,
      steps: model.steps,
      source: model.source,
      createdAt: model.createdAt,
    );

    final list = course3dModels.putIfAbsent(code, () => []);
    list.removeWhere((m) => m.id == normalized.id);
    list.insert(0, normalized);

    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      await client.from('ai_animated_models').upsert({
        'id': normalized.id,
        'tenant_id': tenantId,
        'course_code': code,
        'course_title': courseTitle,
        'title': normalized.title,
        'topic': normalized.topic,
        'prompt': normalized.prompt,
        'scene_json': normalized.toSceneJson(),
        'created_by': client.auth.currentUser?.id,
      });
      await client.rpc('notify_course_students', params: {
        'p_course_code': code,
        'p_title': 'New 3D Interactive Model: ${normalized.title}',
        'p_body':
            'Explore the step-by-step 3D interactive diagram in $courseTitle.',
      });
    } catch (_) {}
  }

  Future<List<Ai3dModel>> fetchAi3dModels({
    String? courseCode,
    String? courseTitle,
  }) async {
    final code = courseCode != null && courseCode.startsWith('c')
        ? courseCode
        : _courseCodeForTitle(courseTitle ?? '');
    final local = List<Ai3dModel>.from(course3dModels[code] ?? const []);

    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) {
      return local;
    }

    try {
      final rows = await client
          .from('ai_animated_models')
          .select()
          .eq('course_code', code)
          .order('created_at', ascending: false);

      final remote = <Ai3dModel>[];
      for (final r in rows) {
        final rawScene = r['scene_json'];
        if (rawScene is Map) {
          remote.add(
            Ai3dModel.fromSceneJson(
              id: r['id'].toString(),
              courseCode: (r['course_code'] ?? code).toString(),
              prompt: (r['prompt'] ?? '').toString(),
              sceneJson: Map<String, dynamic>.from(rawScene),
              createdAt:
                  (r['created_at']?.toString().split('T').first) ?? 'Today',
            ),
          );
        }
      }

      final seen = remote.map((m) => m.id).toSet();
      final merged = [
        ...remote,
        ...local.where((m) => !seen.contains(m.id)),
      ];
      course3dModels[code] = merged;
      return merged;
    } catch (_) {
      return local;
    }
  }

  Future<void> deleteAi3dModel({
    required String modelId,
    required String courseCode,
    String? courseTitle,
  }) async {
    final code = courseCode.startsWith('c')
        ? courseCode
        : _courseCodeForTitle(courseTitle ?? '');
    course3dModels[code]?.removeWhere((m) => m.id == modelId);
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      await client.from('ai_animated_models').delete().eq('id', modelId);
    } catch (_) {}
  }
}
