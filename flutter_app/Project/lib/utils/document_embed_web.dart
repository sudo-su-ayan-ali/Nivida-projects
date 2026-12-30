import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

int _nextPdfViewId = 0;

/// Inline browser PDF viewer backed by a Blob URL (or signed URL) inside an iframe.
class EmbeddedPdfViewer extends StatefulWidget {
  final Uint8List? bytes;
  final String? url;
  final String fileName;

  const EmbeddedPdfViewer({
    super.key,
    this.bytes,
    this.url,
    required this.fileName,
  });

  @override
  State<EmbeddedPdfViewer> createState() => _EmbeddedPdfViewerState();
}

class _EmbeddedPdfViewerState extends State<EmbeddedPdfViewer> {
  late final String _viewType;
  String? _blobUrl;

  @override
  void initState() {
    super.initState();
    _viewType = 'vrlearners-pdf-${_nextPdfViewId++}';
    final bytes = widget.bytes;
    String src = widget.url ?? '';
    if (bytes != null && bytes.isNotEmpty) {
      final blob = web.Blob(
        [bytes.toJS].toJS,
        web.BlobPropertyBag(type: 'application/pdf'),
      );
      _blobUrl = web.URL.createObjectURL(blob);
      src = _blobUrl!;
    }

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int _) {
      final iframe = web.document.createElement('iframe')
          as web.HTMLIFrameElement
        ..src = src
        ..title = widget.fileName
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.border = 'none'
        ..style.backgroundColor = '#ffffff';
      return iframe;
    });
  }

  @override
  void dispose() {
    final blobUrl = _blobUrl;
    if (blobUrl != null) {
      Future<void>.delayed(
        const Duration(seconds: 5),
        () => web.URL.revokeObjectURL(blobUrl),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return HtmlElementView(viewType: _viewType);
  }
}
