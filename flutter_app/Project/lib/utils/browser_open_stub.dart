import 'dart:typed_data';

void openHtmlInNewTab(String html) {
  // No-op on non-web platforms.
}

void openUrlInNewTab(String url) {
  // No-op on non-web platforms.
}

void openBytesInNewTab(
  Uint8List bytes, [
  String mimeType = 'application/octet-stream',
]) {
  // No-op on non-web platforms.
}

void triggerBytesDownload(
  Uint8List bytes,
  String fileName, [
  String mimeType = 'application/octet-stream',
]) {
  // No-op on non-web platforms.
}

void triggerUrlDownload(String url, String fileName) {
  // No-op on non-web platforms.
}
