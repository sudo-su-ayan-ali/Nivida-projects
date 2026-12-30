import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shikshahub/data/mock_data.dart';
import 'package:shikshahub/services/persistence_repository.dart';
import 'package:shikshahub/theme/app_theme.dart';
import 'package:shikshahub/utils/browser_open.dart';
import 'package:shikshahub/utils/document_embed.dart';

/// Opens an in-app preview modal for server-stored PDFs, text/CSV/JSON docs,
/// images, and Google Drive links, with direct Download & Open-in-Tab actions.
Future<void> showDocumentPreviewDialog(
  BuildContext context,
  CourseMaterial material,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => DocumentPreviewDialog(material: material),
  );
}

class DocumentPreviewDialog extends StatefulWidget {
  final CourseMaterial material;

  const DocumentPreviewDialog({
    super.key,
    required this.material,
  });

  @override
  State<DocumentPreviewDialog> createState() => _DocumentPreviewDialogState();
}

class _DocumentPreviewDialogState extends State<DocumentPreviewDialog> {
  late Future<MaterialActionResult> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = PersistenceRepository().fetchMaterialFile(widget.material);
  }

  @override
  void didUpdateWidget(covariant DocumentPreviewDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.material.id != widget.material.id ||
        oldWidget.material.storagePath != widget.material.storagePath ||
        oldWidget.material.externalUrl != widget.material.externalUrl) {
      _loadFuture = PersistenceRepository().fetchMaterialFile(widget.material);
    }
  }

  void _retry() {
    setState(() {
      _loadFuture = PersistenceRepository().fetchMaterialFile(widget.material);
    });
  }

  bool _isTextMime(String mime, String fileName) {
    final lowerName = fileName.toLowerCase();
    return mime.startsWith('text/') ||
        mime == 'application/json' ||
        lowerName.endsWith('.txt') ||
        lowerName.endsWith('.md') ||
        lowerName.endsWith('.csv') ||
        lowerName.endsWith('.json');
  }

  bool _isPdfMime(String mime, String fileName) {
    return mime == 'application/pdf' ||
        fileName.toLowerCase().endsWith('.pdf');
  }

  bool _isImageMime(String mime) => mime.startsWith('image/');

  void _download(MaterialActionResult res) {
    PersistenceRepository().recordMaterialDownload(widget.material.id);
    if (res.isExternalLink && res.externalUrl != null) {
      final target = PersistenceRepository.toDriveDirectDownloadUrl(
        res.externalUrl!,
      );
      triggerUrlDownload(target, res.fileName);
    } else if (res.bytes != null) {
      triggerBytesDownload(res.bytes!, res.fileName, res.mimeType);
    } else if (res.signedUrl != null) {
      triggerUrlDownload(res.signedUrl!, res.fileName);
    } else {
      return;
    }

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Downloading "${res.fileName}"...'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openInNewTab(MaterialActionResult res) {
    PersistenceRepository().recordMaterialDownload(widget.material.id);
    if (res.isExternalLink && res.externalUrl != null) {
      openUrlInNewTab(res.externalUrl!);
    } else if (res.bytes != null) {
      openBytesInNewTab(res.bytes!, res.mimeType);
    } else if (res.signedUrl != null) {
      openUrlInNewTab(res.signedUrl!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dialogWidth = (size.width * 0.9).clamp(320.0, 900.0);
    final dialogHeight = (size.height * 0.82).clamp(360.0, 720.0);

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: AppTheme.cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: FutureBuilder<MaterialActionResult>(
          future: _loadFuture,
          builder: (ctx, snap) {
            final loading = snap.connectionState != ConnectionState.done;
            final res = snap.data;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(res),
                Divider(color: AppTheme.ink.withAlpha(12), height: 1),
                Expanded(
                  child: loading
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 12),
                              Text('Loading document from server...'),
                            ],
                          ),
                        )
                      : (res == null || !res.ok)
                          ? _buildErrorState(
                              res?.message ?? 'Could not load this document.',
                            )
                          : _buildContent(res),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(MaterialActionResult? res) {
    final title = res?.fileName ?? widget.material.title;
    final subtitle = res?.isExternalLink == true
        ? 'Google Drive / External Link'
        : '${widget.material.size} · ${(res?.mimeType ?? PersistenceRepository.resolveMimeType(widget.material))}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.periwinkle.withAlpha(32),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.description_rounded,
                  size: 20,
                  color: AppTheme.periwinkleDark,
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (res != null && res.ok) ...[
                OutlinedButton.icon(
                  onPressed: () => _openInNewTab(res),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Open in Tab'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _download(res),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.navy,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('Download'),
                ),
              ],
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 46,
              color: AppTheme.rose,
            ),
            const SizedBox(height: 12),
            Text(
              'Document Unavailable',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: AppTheme.inkSoft,
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _retry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(MaterialActionResult res) {
    if (res.isExternalLink && res.externalUrl != null) {
      final isDrive = PersistenceRepository.isGoogleDriveUrl(res.externalUrl);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDrive ? Icons.add_to_drive_rounded : Icons.link_rounded,
                size: 52,
                color: AppTheme.emerald,
              ),
              const SizedBox(height: 12),
              Text(
                res.fileName,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.ink,
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Text(
                  isDrive
                      ? 'This resource is hosted on Google Drive. Open it in a tab to preview or use Download to save it.'
                      : 'This external resource opens in a new browser tab.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.inkSoft,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () => _openInNewTab(res),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.emerald,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text(isDrive ? 'Open on Google Drive' : 'Open Link'),
              ),
            ],
          ),
        ),
      );
    }

    if (_isPdfMime(res.mimeType, res.fileName) &&
        (res.bytes != null || res.signedUrl != null)) {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
        child: EmbeddedPdfViewer(
          bytes: res.bytes,
          url: res.signedUrl,
          fileName: res.fileName,
        ),
      );
    }

    if (_isTextMime(res.mimeType, res.fileName) && res.bytes != null) {
      final content = utf8.decode(res.bytes!, allowMalformed: true);
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.ink.withAlpha(12)),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              content.isEmpty ? '(Empty document)' : content,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 12.5,
                color: AppTheme.ink,
                height: 1.55,
              ),
            ),
          ),
        ),
      );
    }

    if (_isImageMime(res.mimeType) && res.bytes != null) {
      return InteractiveViewer(
        child: Center(
          child: Image.memory(res.bytes!, fit: BoxFit.contain),
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.insert_drive_file_rounded,
              size: 52,
              color: AppTheme.periwinkleDark,
            ),
            const SizedBox(height: 12),
            Text(
              res.fileName,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Inline preview is not available for ${res.mimeType}. Click Download to save and open it on your device.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.inkSoft,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: () => _download(res),
              icon: const Icon(Icons.download_rounded, size: 17),
              label: const Text('Download File'),
            ),
          ],
        ),
      ),
    );
  }
}
