import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/models/ai_3d_model.dart';
import 'package:shikshahub/utils/browser_open.dart';

/// Result of uploading, fetching, opening, or downloading a course material.
class MaterialActionResult {
  final bool ok;
  final String message;
  final String fileName;
  final Uint8List? bytes;
  final String? signedUrl;
  final String? externalUrl;
  final String mimeType;
  final bool isExternalLink;

  const MaterialActionResult({
    required this.ok,
    required this.message,
    required this.fileName,
    this.bytes,
    this.signedUrl,
    this.externalUrl,
    this.mimeType = 'application/octet-stream',
    this.isExternalLink = false,
  });
}

/// Unified persistence & synchronization layer across Student, Coordinator,
/// Admin, and Master Admin dashboards, including external Google Drive links.
class PersistenceRepository {
  PersistenceRepository({SupabaseClient? client}) : _explicitClient = client;

  final SupabaseClient? _explicitClient;
  static const _fallbackTenantId = 'a9e8454f-ac6d-485b-9957-96edb0d2cfd4';
  static const courseMaterialsBucket = 'course-materials';
  static String? lastUploadError;
  static final Set<String> pausedCourseIds = {};
  static final Map<String, List<Ai3dModel>> course3dModels = {};
  static final Map<String, List<CourseMaterial>> localUploadedMaterials = {};
  static final Map<String, List<TestSeriesInfo>> localTestSeries = {};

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
    final lower = title.trim().toLowerCase();
    for (final c in courses) {
      if (explicitCode != null && c.id == explicitCode) return c.id;
      if (lower.isNotEmpty && c.title.toLowerCase() == lower) return c.id;
    }
    if (explicitCode != null && explicitCode.isNotEmpty) {
      if (explicitCode.startsWith('c')) return explicitCode;
    }
    if (lower.contains('mechanics')) return 'c1';
    if (lower.contains('organic chemistry') || lower.contains('chemistry')) return 'c2';
    if (lower.contains('cell biology') || lower.contains('biology')) return 'c3';
    if (lower.contains('algebra')) return 'c4';
    if (lower.contains('history')) return 'c5';
    if (lower.contains('python')) return 'c6';
    if (lower.contains('trigonometry')) return 'c7';
    if (lower.contains('economics')) return 'c8';
    return explicitCode != null && explicitCode.isNotEmpty ? explicitCode : 'c1';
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
        for (final c in loaded) {
          final acIdx = assignedCourses.indexWhere(
            (ac) => ac.id == c.id || ac.title.toLowerCase() == c.title.toLowerCase(),
          );
          if (acIdx != -1) {
            final ac = assignedCourses[acIdx];
            assignedCourses[acIdx] = AssignedCourse(
              id: ac.id,
              title: c.title,
              category: c.category,
              videoCount: ac.videoCount,
              totalVideos: ac.totalVideos,
              studentsCount: ac.studentsCount,
              activeStudents: ac.activeStudents,
              avgProgress: ac.avgProgress,
              testSeriesCount: ac.testSeriesCount,
              materials: ac.materials,
              students: ac.students,
              testSeries: ac.testSeries,
              emoji: c.emoji,
            );
          }
        }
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
  // 2. COURSE MATERIALS, SERVER DOCUMENTS & GOOGLE DRIVE LINKS
  // ===========================================================================

  /// Uploads a small document (<= 10 MB) to Supabase Storage `course-materials`
  /// using the canonical course code (`c1`..`c8`) and returns its object path.
  Future<String?> uploadDocumentToServer({
    required String courseCode,
    String? courseTitle,
    required String fileName,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
  }) async {
    lastUploadError = null;
    if (bytes.isEmpty) {
      lastUploadError = 'The selected file is empty (0 bytes).';
      return null;
    }
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) {
      lastUploadError = 'Sign in as a coordinator/teacher to upload files.';
      return null;
    }
    try {
      final tenantId = await _resolveTenantId(client);
      final canonicalCode = _courseCodeForTitle(courseTitle ?? '', courseCode);
      final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path =
          '$tenantId/$canonicalCode/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      await client.storage.from(courseMaterialsBucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mimeType, upsert: true),
          );
      return path;
    } on StorageException catch (e) {
      lastUploadError = e.message;
      return null;
    } catch (e) {
      lastUploadError = e.toString();
      return null;
    }
  }

  /// Resolves a human-friendly download filename preserving the file extension.
  static String resolveDownloadFileName(
    String title, {
    String? mimeType,
    String? storagePath,
  }) {
    final cleanTitle = title.trim().isEmpty ? 'document' : title.trim();
    if (RegExp(r'\.[a-zA-Z0-9]{1,8}$').hasMatch(cleanTitle)) {
      return cleanTitle;
    }
    if (storagePath != null && storagePath.contains('.')) {
      final pathExt = storagePath.split('.').last.toLowerCase();
      if (RegExp(r'^[a-z0-9]{1,8}$').hasMatch(pathExt)) {
        return '$cleanTitle.$pathExt';
      }
    }
    final extFromMime = switch ((mimeType ?? '').toLowerCase()) {
      'application/pdf' => 'pdf',
      'text/plain' => 'txt',
      'text/csv' => 'csv',
      'application/json' => 'json',
      'application/msword' => 'doc',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document' =>
        'docx',
      'application/vnd.ms-powerpoint' => 'ppt',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation' =>
        'pptx',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' =>
        'xlsx',
      'image/png' => 'png',
      'image/jpeg' => 'jpg',
      'video/mp4' => 'mp4',
      _ => null,
    };
    return extFromMime != null ? '$cleanTitle.$extFromMime' : cleanTitle;
  }

  /// Infers MIME type from explicit metadata or filename/path extension.
  static String resolveMimeType(CourseMaterial m) {
    final explicit = m.mimeType?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final ref = '${m.title} ${m.storagePath ?? ''}'.toLowerCase();
    if (ref.contains('.pdf') || m.type == 'pdf') return 'application/pdf';
    if (ref.contains('.txt') || ref.contains('.md')) return 'text/plain';
    if (ref.contains('.csv')) return 'text/csv';
    if (ref.contains('.json')) return 'application/json';
    if (ref.contains('.png')) return 'image/png';
    if (ref.contains('.jpg') || ref.contains('.jpeg')) return 'image/jpeg';
    if (ref.contains('.webp')) return 'image/webp';
    if (ref.contains('.gif')) return 'image/gif';
    if (ref.contains('.doc') && !ref.contains('.docx')) {
      return 'application/msword';
    }
    if (ref.contains('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (ref.contains('.ppt') && !ref.contains('.pptx')) {
      return 'application/vnd.ms-powerpoint';
    }
    if (ref.contains('.pptx')) {
      return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    }
    if (ref.contains('.xlsx')) {
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    return 'application/octet-stream';
  }

  CourseMaterial _materialFromRow(Map<String, dynamic> r) {
    return CourseMaterial(
      id: r['id'].toString(),
      title: (r['title'] ?? 'Resource').toString(),
      type: (r['material_type'] ?? 'pdf').toString(),
      size: (r['file_size'] ?? 'Document').toString(),
      uploadedOn: (r['created_at']?.toString().split('T').first) ?? 'Today',
      downloads: (r['downloads'] as num?)?.toInt() ?? 0,
      externalUrl: r['external_url']?.toString(),
      storagePath: r['storage_path']?.toString(),
      mimeType: r['mime_type']?.toString(),
      sizeBytes: (r['size_bytes'] as num?)?.toInt(),
    );
  }

  Future<List<CourseMaterial>> fetchCourseMaterials({
    String? courseCode,
    String? courseTitle,
  }) async {
    final code = _courseCodeForTitle(courseTitle ?? '', courseCode);
    final local = List<CourseMaterial>.from(localUploadedMaterials[code] ?? const []);
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return local;
    try {
      var query = client.from('course_materials').select();
      if (courseCode != null && courseCode.isNotEmpty) {
        query = query.eq('course_code', code);
      }
      final rows = await query.order('created_at', ascending: false);
      final remote = rows.map<CourseMaterial>(_materialFromRow).toList();
      final seen = remote.map((m) => m.id).toSet();
      return [...remote, ...local.where((m) => !seen.contains(m.id))];
    } catch (_) {
      return local;
    }
  }

  Future<List<({CourseMaterial material, String courseTitle, String courseCode})>>
      fetchEnrolledMaterials(List<String> courseCodes) async {
    final out =
        <({CourseMaterial material, String courseTitle, String courseCode})>[];
    final seenIds = <String>{};

    final client = _clientOrNull;
    if (client != null &&
        client.auth.currentSession != null &&
        courseCodes.isNotEmpty) {
      try {
        final rows = await client
            .from('course_materials')
            .select()
            .inFilter('course_code', courseCodes)
            .order('created_at', ascending: false);
        for (final r in rows) {
          final m = _materialFromRow(r);
          if (!seenIds.add(m.id)) continue;
          out.add((
            material: m,
            courseTitle: (r['course_title'] ?? 'Course').toString(),
            courseCode: (r['course_code'] ?? 'c1').toString(),
          ));
        }
      } catch (_) {}
    }

    for (final code in courseCodes) {
      final title = findCourse(code)?.title ?? 'Course';
      for (final m in localUploadedMaterials[code] ?? const <CourseMaterial>[]) {
        if (!seenIds.add(m.id)) continue;
        out.add((material: m, courseTitle: title, courseCode: code));
      }
      for (final ac in assignedCourses) {
        final acCode = _courseCodeForTitle(ac.title, ac.id);
        if (acCode == code || ac.id == code) {
          for (final m in ac.materials) {
            if (!seenIds.add(m.id)) continue;
            out.add((material: m, courseTitle: ac.title, courseCode: code));
          }
        }
      }
    }
    return out;
  }

  /// Downloads exact bytes (and/or signed URL) for a server-stored material
  /// or returns link metadata for Google Drive resources.
  Future<MaterialActionResult> fetchMaterialFile(CourseMaterial m) async {
    final mimeType = resolveMimeType(m);
    final fileName = resolveDownloadFileName(
      m.title,
      mimeType: mimeType,
      storagePath: m.storagePath,
    );
    final hasDrive = m.externalUrl != null && m.externalUrl!.trim().isNotEmpty;
    if (hasDrive) {
      final url = normalizeResourceUrl(m.externalUrl) ?? m.externalUrl!.trim();
      return MaterialActionResult(
        ok: true,
        message: 'Google Drive link ready.',
        fileName: fileName,
        externalUrl: url,
        mimeType: mimeType,
        isExternalLink: true,
      );
    }

    final storagePath = m.storagePath?.trim();
    if (storagePath == null || storagePath.isEmpty) {
      return MaterialActionResult(
        ok: false,
        message:
            'No file is attached on the server for "${m.title}". Ask your coordinator to re-upload it or share a Google Drive link.',
        fileName: fileName,
        mimeType: mimeType,
      );
    }

    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) {
      return MaterialActionResult(
        ok: false,
        message: 'Please sign in to access "${m.title}".',
        fileName: fileName,
        mimeType: mimeType,
      );
    }

    Uint8List? bytes;
    String? signedUrl;
    String? errorDetail;

    try {
      bytes = await client.storage
          .from(courseMaterialsBucket)
          .download(storagePath);
    } on StorageException catch (e) {
      errorDetail = e.message;
    } catch (e) {
      errorDetail = e.toString();
    }

    try {
      signedUrl = await client.storage
          .from(courseMaterialsBucket)
          .createSignedUrl(storagePath, 3600);
    } on StorageException catch (e) {
      errorDetail ??= e.message;
    } catch (e) {
      errorDetail ??= e.toString();
    }

    if (bytes != null || signedUrl != null) {
      return MaterialActionResult(
        ok: true,
        message: 'Loaded "$fileName".',
        fileName: fileName,
        bytes: bytes,
        signedUrl: signedUrl,
        mimeType: mimeType,
      );
    }

    final friendly = (errorDetail ?? '').toLowerCase().contains('not found') ||
            (errorDetail ?? '').toLowerCase().contains('policy')
        ? 'Could not access "$fileName" (permission denied or file missing). Confirm you are enrolled in this course.'
        : 'Could not load "$fileName": ${errorDetail ?? 'Storage error'}';
    return MaterialActionResult(
      ok: false,
      message: friendly,
      fileName: fileName,
      mimeType: mimeType,
    );
  }

  /// Opens or downloads a Coordinator-uploaded resource (server file or Google Drive link)
  /// with truthful error reporting.
  Future<MaterialActionResult> accessMaterial(
    CourseMaterial m, {
    bool download = false,
  }) async {
    final result = await fetchMaterialFile(m);
    if (!result.ok) return result;

    recordMaterialDownload(m.id);

    if (result.isExternalLink && result.externalUrl != null) {
      final target = download
          ? toDriveDirectDownloadUrl(result.externalUrl!)
          : result.externalUrl!;
      openUrlInNewTab(target);
      return MaterialActionResult(
        ok: true,
        message: isGoogleDriveUrl(result.externalUrl)
            ? (download
                ? 'Opening Google Drive download for "${result.fileName}"...'
                : 'Opening "${result.fileName}" on Google Drive...')
            : 'Opening "${result.fileName}"...',
        fileName: result.fileName,
        externalUrl: result.externalUrl,
        mimeType: result.mimeType,
        isExternalLink: true,
      );
    }

    if (download) {
      if (result.bytes != null) {
        triggerBytesDownload(result.bytes!, result.fileName, result.mimeType);
        return MaterialActionResult(
          ok: true,
          message: 'Downloading "${result.fileName}"...',
          fileName: result.fileName,
          bytes: result.bytes,
          signedUrl: result.signedUrl,
          mimeType: result.mimeType,
        );
      }
      if (result.signedUrl != null) {
        triggerUrlDownload(result.signedUrl!, result.fileName);
        return MaterialActionResult(
          ok: true,
          message: 'Opening download link for "${result.fileName}"...',
          fileName: result.fileName,
          signedUrl: result.signedUrl,
          mimeType: result.mimeType,
        );
      }
    } else {
      if (result.bytes != null) {
        openBytesInNewTab(result.bytes!, result.mimeType);
        return MaterialActionResult(
          ok: true,
          message: 'Opening "${result.fileName}"...',
          fileName: result.fileName,
          bytes: result.bytes,
          signedUrl: result.signedUrl,
          mimeType: result.mimeType,
        );
      }
      if (result.signedUrl != null) {
        openUrlInNewTab(result.signedUrl!);
        return MaterialActionResult(
          ok: true,
          message: 'Opening "${result.fileName}"...',
          fileName: result.fileName,
          signedUrl: result.signedUrl,
          mimeType: result.mimeType,
        );
      }
    }

    return MaterialActionResult(
      ok: false,
      message: 'Could not open "${result.fileName}".',
      fileName: result.fileName,
      mimeType: result.mimeType,
    );
  }

  /// Convenience wrapper returning whether [accessMaterial] succeeded.
  Future<bool> openOrDownloadMaterial(
    CourseMaterial m, {
    bool download = false,
  }) async {
    final res = await accessMaterial(m, download: download);
    return res.ok;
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
        byCourseCode.putIfAbsent(code, () => []).add(_materialFromRow(r));
      }

      for (var i = 0; i < assignedCourses.length; i++) {
        final ac = assignedCourses[i];
        final mappedCode = _courseCodeForTitle(ac.title, ac.id);
        final remoteMats = [
          ...?byCourseCode[ac.id],
          if (mappedCode != ac.id) ...?byCourseCode[mappedCode],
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
    final courseCode = _courseCodeForTitle(courseTitle, courseIdOrTitle);
    localUploadedMaterials
        .putIfAbsent(courseCode, () => [])
        ..removeWhere((m) => m.id == material.id)
        ..insert(0, material);

    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      final cleanUrl = normalizeResourceUrl(material.externalUrl);
      await client.from('course_materials').upsert({
        'id': material.id,
        'tenant_id': tenantId,
        'course_code': courseCode,
        'course_title': courseTitle,
        'title': material.title,
        'material_type': material.type,
        'external_url': cleanUrl,
        'storage_path': material.storagePath,
        'mime_type': material.mimeType,
        'size_bytes': material.sizeBytes,
        'file_size': material.size,
        'downloads': material.downloads,
        'uploaded_by': client.auth.currentUser?.id,
      });
      await client.rpc('notify_course_students', params: {
        'p_course_code': courseCode,
        'p_title': 'New ${material.type.toUpperCase()} added: $courseTitle',
        'p_body': cleanUrl != null
            ? '${material.title} is ready on Google Drive. Open course resources to view or download.'
            : '${material.title} (${material.size}) was uploaded and is ready to download.',
      });
    } catch (_) {}
  }

  Future<void> notifyCourseUpdated({
    required String courseIdOrTitle,
    required String courseTitle,
    required String summary,
  }) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final courseCode = _courseCodeForTitle(courseTitle, courseIdOrTitle);
      await client.rpc('notify_course_students', params: {
        'p_course_code': courseCode,
        'p_title': 'Course Updated: $courseTitle',
        'p_body': summary,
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
    String? courseId,
  }) async {
    final courseCode = _courseCodeForTitle(courseTitle, courseId);
    localTestSeries
        .putIfAbsent(courseCode, () => [])
        ..removeWhere((t) => t.id == item.id)
        ..insert(0, item);

    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      final tenantId = await _resolveTenantId(client);
      final mins =
          int.tryParse(item.duration.replaceAll(RegExp(r'[^0-9]'), '')) ?? 45;
      await client.from('test_series_items').upsert({
        'id': item.id,
        'tenant_id': tenantId,
        'course_code': courseCode,
        'course_title': courseTitle,
        'title': item.title,
        'questions_count': item.questions,
        'duration_minutes': mins,
        'scheduled_label': item.scheduledOn,
        'status': item.status,
        'resource_url': normalizeResourceUrl(item.resourceUrl),
        'storage_path': item.storagePath,
        'created_by': client.auth.currentUser?.id,
      });
      await client.rpc('notify_course_students', params: {
        'p_course_code': courseCode,
        'p_title': 'New Test / Question Paper: $courseTitle',
        'p_body': '${item.title} (${item.questions} questions) is now available.',
      });
    } catch (_) {}
  }

  Future<List<TestSeriesInfo>> fetchTestSeriesForCourse({
    String? courseCode,
    String? courseTitle,
  }) async {
    final code = _courseCodeForTitle(courseTitle ?? '', courseCode);
    final local = List<TestSeriesInfo>.from(localTestSeries[code] ?? const []);
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return local;
    try {
      final rows = await client
          .from('test_series_items')
          .select()
          .eq('course_code', code)
          .order('created_at', ascending: false);
      final remote = rows
          .map<TestSeriesInfo>(
            (r) => TestSeriesInfo(
              id: r['id'].toString(),
              title: (r['title'] ?? 'Test Series').toString(),
              questions: (r['questions_count'] as num?)?.toInt() ?? 25,
              duration: '${(r['duration_minutes'] as num?)?.toInt() ?? 45} min',
              scheduledOn: (r['scheduled_label'] ?? 'Upcoming').toString(),
              attempts: 0,
              status: (r['status'] ?? 'upcoming').toString(),
              avgScore: 0,
              resourceUrl: r['resource_url']?.toString(),
              storagePath: r['storage_path']?.toString(),
            ),
          )
          .toList();
      final seen = remote.map((t) => t.id).toSet();
      return [...remote, ...local.where((t) => !seen.contains(t.id))];
    } catch (_) {
      return local;
    }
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
                storagePath: r['storage_path']?.toString(),
              ),
            );
      }

      for (var i = 0; i < assignedCourses.length; i++) {
        final ac = assignedCourses[i];
        final code = _courseCodeForTitle(ac.title, ac.id);
        final remote = [
          ...?byCourse[ac.id],
          if (code != ac.id) ...?byCourse[code],
        ];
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
    final code = _courseCodeForTitle(courseTitle ?? '', courseCode);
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

  Future<List<Ai3dModel>> fetchEnrolled3dModels(List<String> courseCodes) async {
    final out = <Ai3dModel>[];
    final seen = <String>{};
    final client = _clientOrNull;

    if (client != null &&
        client.auth.currentSession != null &&
        courseCodes.isNotEmpty) {
      try {
        final rows = await client
            .from('ai_animated_models')
            .select()
            .inFilter('course_code', courseCodes)
            .order('created_at', ascending: false);
        for (final r in rows) {
          final rawScene = r['scene_json'];
          if (rawScene is Map) {
            final model = Ai3dModel.fromSceneJson(
              id: r['id'].toString(),
              courseCode: (r['course_code'] ?? 'c1').toString(),
              prompt: (r['prompt'] ?? '').toString(),
              sceneJson: Map<String, dynamic>.from(rawScene),
              createdAt:
                  (r['created_at']?.toString().split('T').first) ?? 'Today',
            );
            if (seen.add(model.id)) out.add(model);
          }
        }
      } catch (_) {}
    }

    for (final code in courseCodes) {
      for (final m in course3dModels[code] ?? const <Ai3dModel>[]) {
        if (seen.add(m.id)) out.add(m);
      }
    }
    return out;
  }

  Future<void> deleteAi3dModel({
    required String modelId,
    required String courseCode,
    String? courseTitle,
  }) async {
    final code = _courseCodeForTitle(courseTitle ?? '', courseCode);
    course3dModels[code]?.removeWhere((m) => m.id == modelId);
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) return;
    try {
      await client.from('ai_animated_models').delete().eq('id', modelId);
    } catch (_) {}
  }

  // ===========================================================================
  // 7. COORDINATOR AUTH PROVISIONING & PASSWORD MANAGEMENT (Master Admin)
  // ===========================================================================

  Future<({bool ok, String message, String? userId})>
      _invokeCoordinatorAccount(Map<String, dynamic> body) async {
    final client = _clientOrNull;
    if (client == null || client.auth.currentSession == null) {
      return (
        ok: false,
        message: 'Sign in as Master Admin to manage coordinator logins.',
        userId: null,
      );
    }
    try {
      final res = await client.functions.invoke(
        'manage-coordinator-account',
        body: body,
      );
      final data = res.data;
      if (data is Map && data['ok'] == true) {
        return (
          ok: true,
          message: (data['message'] ?? 'Coordinator account updated.')
              .toString(),
          userId: data['userId']?.toString(),
        );
      }
      final errMsg = (data is Map ? data['error'] : null)?.toString() ??
          'Failed to update coordinator account.';
      return (ok: false, message: errMsg, userId: null);
    } on FunctionException catch (e) {
      final details = e.details;
      final errMsg = (details is Map ? details['error'] : null)?.toString() ??
          e.reasonPhrase ??
          e.toString();
      return (ok: false, message: errMsg, userId: null);
    } catch (e) {
      return (ok: false, message: e.toString(), userId: null);
    }
  }

  /// Creates or updates a coordinator login (`role = teacher`) inside Supabase
  /// Auth via the `manage-coordinator-account` Edge Function without storing
  /// plaintext passwords in app tables.
  Future<({bool ok, String message, String? userId})> createCoordinatorAccount({
    required Coordinator coordinator,
    required String password,
    String designation = 'Coordinator',
  }) {
    return _invokeCoordinatorAccount({
      'action': 'create',
      'coordinatorId': coordinator.id,
      'fullName': coordinator.name,
      'email': coordinator.email.trim().toLowerCase(),
      'phone': coordinator.phone,
      'designation': designation,
      'salaryAmount': coordinator.salaryAmount,
      'password': password,
    });
  }

  /// Resets a coordinator's password securely via Supabase Auth Admin API.
  Future<({bool ok, String message, String? userId})> updateCoordinatorPassword({
    required String email,
    required String fullName,
    required String newPassword,
    String designation = 'Coordinator',
  }) {
    return _invokeCoordinatorAccount({
      'action': 'update_password',
      'email': email.trim().toLowerCase(),
      'fullName': fullName,
      'designation': designation,
      'password': newPassword,
    });
  }
}
