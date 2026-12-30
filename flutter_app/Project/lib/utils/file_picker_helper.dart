import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

/// Maximum file size (10 MB) stored directly on the Supabase Storage server.
/// Larger documents, videos, and photos should be shared via Google Drive.
const int kMaxServerDocumentBytes = 10 * 1024 * 1024;

class PickedFileResult {
  final String name;
  final String sizeLabel;
  final int sizeBytes;
  final String? extension;
  final Uint8List? bytes;

  const PickedFileResult({
    required this.name,
    required this.sizeLabel,
    this.sizeBytes = 0,
    this.extension,
    this.bytes,
  });

  bool get isImageOrVideo {
    final ext = (extension ?? '').toLowerCase();
    return const {
      'png',
      'jpg',
      'jpeg',
      'webp',
      'gif',
      'heic',
      'mp4',
      'mov',
      'mkv',
      'avi',
      'webm',
    }.contains(ext);
  }

  bool get shouldUseGoogleDrive =>
      isImageOrVideo || sizeBytes > kMaxServerDocumentBytes;

  String get mimeType {
    switch ((extension ?? '').toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'txt':
      case 'md':
        return 'text/plain';
      case 'csv':
        return 'text/csv';
      case 'json':
        return 'application/json';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'mp4':
        return 'video/mp4';
      default:
        return 'application/octet-stream';
    }
  }
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '1.0 MB';
  const mb = 1024 * 1024;
  if (bytes >= mb) {
    return '${(bytes / mb).toStringAsFixed(1)} MB';
  }
  final kb = (bytes / 1024).clamp(1, 999999).round();
  return '$kb KB';
}

/// Opens the native file manager for [materialType] (`video`, `photo`, `notes`, `pdf`, `test`).
/// Returns `null` if the user cancelled, or throws [MissingPluginException]
/// in headless test environments without a platform plugin channel.
Future<PickedFileResult?> pickMaterialFromDevice(String materialType) async {
  try {
    final FileType fileType;
    final List<String>? allowedExtensions;
    switch (materialType) {
      case 'video':
        fileType = FileType.video;
        allowedExtensions = null;
        break;
      case 'photo':
      case 'image':
        fileType = FileType.image;
        allowedExtensions = null;
        break;
      case 'test':
        fileType = FileType.custom;
        allowedExtensions = const ['pdf', 'csv', 'json', 'xlsx', 'doc', 'docx', 'txt'];
        break;
      default:
        fileType = FileType.custom;
        allowedExtensions = const ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'txt', 'md'];
        break;
    }

    final files = await FilePicker.pickFiles(
      type: fileType,
      allowedExtensions: allowedExtensions,
    );
    if (files.isEmpty) {
      return null;
    }

    final file = files.first;
    Uint8List? bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      bytes = null;
    }
    final byteLength =
        bytes?.length ?? file.lengthSync() ?? await file.length() ?? 0;

    return PickedFileResult(
      name: file.name,
      sizeLabel: _formatBytes(byteLength),
      sizeBytes: byteLength,
      extension: file.extension,
      bytes: bytes,
    );
  } on PlatformException {
    rethrow;
  }
}
