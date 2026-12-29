import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

class PickedFileResult {
  final String name;
  final String sizeLabel;

  const PickedFileResult({required this.name, required this.sizeLabel});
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

/// Opens the native file manager for [materialType] ('video', 'notes', 'pdf', or 'test').
/// Returns `null` if the user cancelled, or throws [MissingPluginException]
/// in headless test environments without a platform plugin channel.
Future<PickedFileResult?> pickMaterialFromDevice(String materialType) async {
  try {
    final allowedExtensions = switch (materialType) {
      'video' => null,
      'test' => const ['pdf', 'csv', 'json', 'xlsx', 'doc', 'docx', 'txt'],
      _ => const ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'txt', 'md'],
    };
    final files = await FilePicker.pickFiles(
      type: materialType == 'video' ? FileType.video : FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (files.isEmpty) {
      return null;
    }
    final file = files.first;
    final byteLength = file.lengthSync() ?? await file.length() ?? 0;
    return PickedFileResult(
      name: file.name,
      sizeLabel: _formatBytes(byteLength),
    );
  } on PlatformException {
    rethrow;
  }
}
