import 'package:web/web.dart' as web;

void openHtmlInNewTab(String html) {
  final dataUri = 'data:text/html;charset=utf-8,${Uri.encodeComponent(html)}';
  web.window.open(dataUri, '_blank');
}

void openUrlInNewTab(String url) {
  web.window.open(url, '_blank');
}
