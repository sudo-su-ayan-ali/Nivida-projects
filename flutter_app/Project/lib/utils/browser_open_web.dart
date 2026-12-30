import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void openHtmlInNewTab(String html) {
  final dataUri = 'data:text/html;charset=utf-8,${Uri.encodeComponent(html)}';
  web.window.open(dataUri, '_blank');
}

void openUrlInNewTab(String url) {
  web.window.open(url, '_blank');
}

void triggerBytesDownload(
  Uint8List bytes,
  String fileName, [
  String mimeType = 'application/octet-stream',
]) {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName;
  anchor.click();
  web.URL.revokeObjectURL(url);
}
