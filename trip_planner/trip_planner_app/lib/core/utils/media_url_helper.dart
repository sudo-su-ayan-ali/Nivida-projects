/// Helper utilities for classifying and handling media URLs (images, direct
/// videos, and external video links such as YouTube or Instagram Reels).
enum MediaUrlKind {
  directVideo,
  externalVideo,
  image,
}

class MediaUrlHelper {
  MediaUrlHelper._();

  static const _videoExtensions = <String>[
    '.mp4',
    '.mov',
    '.m4v',
    '.webm',
    '.m3u8',
    '.avi',
    '.mkv',
  ];

  static const _imageExtensions = <String>[
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.gif',
    '.avif',
    '.bmp',
  ];

  static const _externalVideoHosts = <String>[
    'youtube.com',
    'youtu.be',
    'instagram.com',
    'vimeo.com',
    'dailymotion.com',
    'facebook.com',
    'fb.watch',
  ];

  /// Returns `true` when [url] clearly points to a static image file or known
  /// image CDN (e.g., Unsplash).
  static bool isLikelyImage(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final uri = Uri.tryParse(url.trim().toLowerCase());
    if (uri == null) return false;
    final path = uri.path.toLowerCase();
    if (_imageExtensions.any(path.endsWith)) return true;
    final host = uri.host.toLowerCase();
    if (host.contains('images.unsplash.com') ||
        host.contains('img.youtube.com')) {
      return true;
    }
    return false;
  }

  /// Classifies a [url] into [MediaUrlKind.directVideo],
  /// [MediaUrlKind.externalVideo], or [MediaUrlKind.image].
  static MediaUrlKind classify(String? url, {bool preferVideo = false}) {
    if (url == null || url.trim().isEmpty) {
      return MediaUrlKind.image;
    }
    final trimmed = url.trim().toLowerCase();
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return MediaUrlKind.image;

    final path = uri.path.toLowerCase();
    if (_videoExtensions.any(path.endsWith)) {
      return MediaUrlKind.directVideo;
    }

    final host = uri.host.toLowerCase();
    if (_externalVideoHosts.any((h) => host == h || host.endsWith('.$h'))) {
      return MediaUrlKind.externalVideo;
    }

    if (preferVideo && !isLikelyImage(url)) {
      return MediaUrlKind.directVideo;
    }

    return MediaUrlKind.image;
  }

  /// Extracts a YouTube video ID from standard watch, shorts, or youtu.be URLs.
  static String? extractYouTubeId(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final uri = Uri.tryParse(url.trim());
    if (uri == null) return null;

    final host = uri.host.toLowerCase();
    if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
      return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
    }

    if (host == 'youtube.com' || host.endsWith('.youtube.com')) {
      for (final segment in const ['shorts', 'live', 'embed']) {
        if (uri.pathSegments.contains(segment)) {
          final idx = uri.pathSegments.indexOf(segment);
          if (idx + 1 < uri.pathSegments.length) {
            return uri.pathSegments[idx + 1];
          }
        }
      }
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  /// Returns a thumbnail URL for YouTube links, or `null` for other URLs.
  static String? deriveThumbnailUrl(String? url) {
    final ytId = extractYouTubeId(url);
    if (ytId != null && ytId.isNotEmpty) {
      return 'https://img.youtube.com/vi/$ytId/hqdefault.jpg';
    }
    return null;
  }

  /// Returns an embed-friendly URL for in-app WebView playback.
  /// Converts YouTube watch/shorts/youtu.be URLs into `youtube.com/embed/...`
  /// and Instagram reel/post URLs into `/embed/`.
  static String buildEmbedUrl(String url) {
    final trimmed = url.trim();
    final ytId = extractYouTubeId(trimmed);
    if (ytId != null && ytId.isNotEmpty) {
      return 'https://www.youtube-nocookie.com/embed/$ytId?autoplay=1&playsinline=1&mute=1&controls=1&modestbranding=1&iv_load_policy=3&loop=1&playlist=$ytId&rel=0';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.host.toLowerCase().contains('instagram.com')) {
      final cleanPath = uri.path.endsWith('/')
          ? uri.path.substring(0, uri.path.length - 1)
          : uri.path;
      if (!cleanPath.endsWith('/embed')) {
        return '${uri.scheme}://${uri.host}$cleanPath/embed/';
      }
    }
    return trimmed;
  }

  /// Resolves the effective `(videoUrl, photoUrl)` pair for a story/reel.
  static ({String? videoUrl, String? photoUrl}) resolveMediaUrls({
    String? rawVideoUrl,
    String? rawPhotoUrl,
    bool isReel = false,
  }) {
    final photoKind = classify(rawPhotoUrl, preferVideo: isReel);
    final videoUrl = (rawVideoUrl != null && rawVideoUrl.trim().isNotEmpty)
        ? rawVideoUrl.trim()
        : (photoKind != MediaUrlKind.image ? rawPhotoUrl?.trim() : null);
    final photoUrl = (rawPhotoUrl != null &&
            rawPhotoUrl.trim().isNotEmpty &&
            photoKind == MediaUrlKind.image)
        ? rawPhotoUrl.trim()
        : deriveThumbnailUrl(videoUrl);
    return (videoUrl: videoUrl, photoUrl: photoUrl);
  }

  /// Estimates an initial aspect ratio (width / height) from a media URL
  /// before video/image metadata finishes loading.
  static double guessAspectRatio({
    String? videoUrl,
    String? photoUrl,
    bool isReel = false,
  }) {
    final target = (videoUrl != null && videoUrl.trim().isNotEmpty)
        ? videoUrl.trim().toLowerCase()
        : (photoUrl?.trim().toLowerCase() ?? '');
    if (target.contains('instagram.com/reel/') ||
        target.contains('youtube.com/shorts/')) {
      return 9 / 16;
    }
    if (target.contains('instagram.com/p/')) {
      return 4 / 5;
    }
    if (target.contains('youtube.com') || target.contains('youtu.be')) {
      return 16 / 9;
    }
    return isReel ? (9 / 16) : (4 / 5);
  }

  /// Returns `true` for long-form YouTube videos (watch / youtu.be / live),
  /// and `false` for YouTube Shorts or non-YouTube URLs.
  static bool isLongYouTubeVideo(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final lower = url.trim().toLowerCase();
    if (lower.contains('youtube.com/shorts/')) return false;
    return extractYouTubeId(url) != null ||
        lower.contains('youtube.com/results');
  }
}
