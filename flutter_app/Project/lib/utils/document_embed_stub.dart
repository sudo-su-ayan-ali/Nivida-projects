import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Non-web fallback widget when inline browser PDF rendering is unavailable.
class EmbeddedPdfViewer extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.picture_as_pdf_rounded, size: 48),
            const SizedBox(height: 12),
            Text(
              fileName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Use Open in Browser or Download to view this PDF on this device.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
