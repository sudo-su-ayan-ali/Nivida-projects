import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void _clickTemporaryAnchor(
  String href, {
  String? download,
  bool newTab = false,
}) {
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = href
    ..style.display = 'none';
  if (download != null && download.isNotEmpty) {
    anchor.download = download;
  }
  if (newTab) {
    anchor.target = '_blank';
    anchor.rel = 'noopener noreferrer';
  }
  final body = web.document.body;
  body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
}

String _createBlobUrl(Uint8List bytes, String mimeType) {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  return web.URL.createObjectURL(blob);
}

void _revokeLater(String url) {
  // Keep Blob URL alive long enough for browsers to finish streaming/viewing.
  Future<void>.delayed(
    const Duration(seconds: 60),
    () => web.URL.revokeObjectURL(url),
  );
}

void openHtmlInNewTab(String html) {
  final dataUri = 'data:text/html;charset=utf-8,${Uri.encodeComponent(html)}';
  _clickTemporaryAnchor(dataUri, newTab: true);
}

void openUrlInNewTab(String url) {
  _clickTemporaryAnchor(url, newTab: true);
}

void openBytesInNewTab(
  Uint8List bytes, [
  String mimeType = 'application/octet-stream',
]) {
  final url = _createBlobUrl(bytes, mimeType);
  _clickTemporaryAnchor(url, newTab: true);
  _revokeLater(url);
}

void triggerBytesDownload(
  Uint8List bytes,
  String fileName, [
  String mimeType = 'application/octet-stream',
]) {
  final url = _createBlobUrl(bytes, mimeType);
  _clickTemporaryAnchor(url, download: fileName);
  _revokeLater(url);
}

void triggerUrlDownload(String url, String fileName) {
  _clickTemporaryAnchor(url, download: fileName, newTab: true);
}
