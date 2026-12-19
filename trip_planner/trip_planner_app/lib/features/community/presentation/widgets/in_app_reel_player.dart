import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/media_url_helper.dart';

/// Reusable full-bleed in-app reel media player.
///
/// - Direct video URLs (`.mp4`, `.mov`, `.m3u8`, etc.) play natively via
///   [VideoPlayerController.networkUrl] with looping, tap-to-pause, and mute.
/// - External video links (YouTube, Shorts, Instagram, etc.) load in an
///   embedded [WebViewWidget] on mobile, with an external-open fallback on Web
///   or if embedding fails.
/// - Image-only stories render [Image.network].
class InAppReelPlayer extends StatefulWidget {
  final String? videoUrl;
  final String? photoUrl;
  final bool isActive;
  final VoidCallback? onDoubleTap;

  const InAppReelPlayer({
    super.key,
    this.videoUrl,
    this.photoUrl,
    this.isActive = true,
    this.onDoubleTap,
  });

  @override
  State<InAppReelPlayer> createState() => _InAppReelPlayerState();
}

class _InAppReelPlayerState extends State<InAppReelPlayer> {
  VideoPlayerController? _videoController;
  WebViewController? _webController;

  static bool _preferredMuted = false;

  bool _isInitializing = false;
  bool _hasError = false;
  String? _errorMessage;
  bool _isMuted = _preferredMuted;
  bool _isPausedByUser = false;

  MediaUrlKind get _videoKind =>
      MediaUrlHelper.classify(widget.videoUrl, preferVideo: true);

  bool get _hasVideo =>
      widget.videoUrl != null && widget.videoUrl!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _initMedia();
    }
  }

  @override
  void didUpdateWidget(covariant InAppReelPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeControllers();
      if (widget.isActive) {
        _initMedia();
      }
      return;
    }
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        _initMedia();
      } else {
        // Release WebView / MediaCodec resources for inactive feed cards to
        // prevent ANR and GPU buffer exhaustion during scrolling.
        _disposeControllers();
        if (mounted) {
          setState(() => _isInitializing = false);
        }
      }
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _videoController?.dispose();
    _videoController = null;
    _webController = null;
  }

  Future<void> _initMedia() async {
    if (!_hasVideo) return;
    final url = widget.videoUrl!.trim();

    setState(() {
      _isInitializing = true;
      _hasError = false;
      _errorMessage = null;
      _isPausedByUser = false;
    });

    if (_videoKind == MediaUrlKind.directVideo) {
      await _initDirectVideo(url);
    } else if (_videoKind == MediaUrlKind.externalVideo && !kIsWeb) {
      _initWebView(url);
    } else {
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  Future<void> _initDirectVideo(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _hasError = true;
        });
      }
      return;
    }

    final controller = VideoPlayerController.networkUrl(uri);
    _videoController = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(_isMuted ? 0.0 : 1.0);
      if (widget.isActive && !_isPausedByUser) {
        await controller.play();
      }
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _hasError = true;
          _errorMessage = e.toString();
        });
      }
    }
  }

  void _initWebView(String url) {
    final ytId = MediaUrlHelper.extractYouTubeId(url);
    final embedUrl = MediaUrlHelper.buildEmbedUrl(url);
    final uri = Uri.tryParse(embedUrl);
    if (uri == null) {
      setState(() {
        _isInitializing = false;
        _hasError = true;
      });
      return;
    }

    late final WebViewController controller;
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _injectFullBleedMediaScript(controller);
            if (mounted) setState(() => _isInitializing = false);
          },
          onWebResourceError: (_) {
            if (mounted) {
              setState(() {
                _isInitializing = false;
                _hasError = true;
              });
            }
          },
        ),
      );

    if (ytId != null && ytId.isNotEmpty) {
      final parsedYt = Uri.tryParse(embedUrl);
      final cleanYtUrl = parsedYt != null
          ? parsedYt.replace(
              queryParameters: {
                ...parsedYt.queryParameters,
                'controls': '0',
                'modestbranding': '1',
                'rel': '0',
                'showinfo': '0',
                'iv_load_policy': '3',
                'playsinline': '1',
                'enablejsapi': '1',
                'mute': _isMuted ? '1' : '0',
              },
            ).toString()
          : embedUrl;
      final html = '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: #000; overflow: hidden; }
    iframe { position: fixed; top: 0; left: 0; width: 100%; height: 100%; border: 0; }
  </style>
</head>
<body>
  <iframe
    src="$cleanYtUrl"
    allow="autoplay; encrypted-media; picture-in-picture; fullscreen"
    referrerpolicy="strict-origin-when-cross-origin"
    allowfullscreen>
  </iframe>
</body>
</html>
''';
      controller.loadHtmlString(
        html,
        baseUrl: 'https://www.youtube-nocookie.com',
      );
    } else {
      controller.loadRequest(uri);
    }

    _webController = controller;
  }

  Future<void> _injectFullBleedMediaScript(WebViewController controller) async {
    const js = r'''
      (function() {
        var isYouTube = location.hostname.indexOf('youtube.com') !== -1;
        var styleId = 'bharat-yatra-fullbleed-style';
        if (!document.getElementById(styleId)) {
          var style = document.createElement('style');
          style.id = styleId;
          style.innerHTML = isYouTube ? `
            html, body {
              margin: 0 !important;
              padding: 0 !important;
              width: 100% !important;
              height: 100% !important;
              overflow: hidden !important;
              background: #000 !important;
            }
            .ytp-chrome-top, .ytp-chrome-bottom, .ytp-title,
            .ytp-title-channel, .ytp-watermark, .ytp-pause-overlay,
            .ytp-share-button, .ytp-watch-later-button,
            .ytp-show-cards-title, .ytp-ce-element,
            .ytp-endscreen-content, .ytp-gradient-top,
            .ytp-gradient-bottom, .ytp-cards-teaser,
            .ytp-suggestion-set, .ytp-scroll-min,
            .ytp-ce-video, .ytp-ce-playlist, .ytp-ce-channel,
            .ytp-related-videos, .ytp-videowall-still,
            ytm-related-videos, .reel-player-overlay-actions,
            [aria-label*="Like"], [aria-label*="Comment"],
            [aria-label*="Share"], [aria-label*="Watch later"] {
              display: none !important;
              opacity: 0 !important;
              pointer-events: none !important;
            }
          ` : `
            html, body {
              margin: 0 !important;
              padding: 0 !important;
              width: 100% !important;
              height: 100% !important;
              overflow: hidden !important;
              background: #000 !important;
            }
            .Header, .Footer, .SocialProof, .WatchOnInstagram,
            .HoverCard, .Caption, .Feedback, .EmbedSidecar,
            [class*="Header"], [class*="Footer"], [class*="SocialProof"],
            [class*="WatchOn"], [class*="Feedback"], [class*="Caption"],
            [class*="LikeButton"], [class*="CommentButton"], [class*="ShareButton"],
            [aria-label="Like"], [aria-label="Comment"], [aria-label="Share"],
            [role="dialog"], [data-testid="login-modal"],
            a[href*="instagram.com"] {
              display: none !important;
              opacity: 0 !important;
              pointer-events: none !important;
            }
            video {
              position: fixed !important;
              top: 0 !important;
              left: 0 !important;
              width: 100% !important;
              height: 100% !important;
              margin: 0 !important;
              padding: 0 !important;
              object-fit: contain !important;
              z-index: 2147483647 !important;
              background: #000 !important;
            }
          `;
          document.head.appendChild(style);
        }
        function dismissPopups() {
          var closeSelectors = [
            '[aria-label="Close"]',
            '[aria-label="close"]',
            '[aria-label="Dismiss"]',
            'svg[aria-label="Close"]',
            '[role="dialog"] button'
          ];
          closeSelectors.forEach(function(sel) {
            document.querySelectorAll(sel).forEach(function(el) {
              var btn = el.closest('button, [role="button"]') || el;
              if (btn && typeof btn.click === 'function') {
                btn.click();
              }
            });
          });
        }
        function applyFit(v) {
          v.style.objectFit = 'contain';
        }
        function setupVideos() {
          dismissPopups();
          var videos = document.querySelectorAll('video');
          videos.forEach(function(v) {
            v.playsInline = true;
            v.loop = true;
            v.controls = false;
            if (!isYouTube) {
              v.style.position = 'fixed';
              v.style.top = '0';
              v.style.left = '0';
              v.style.width = '100%';
              v.style.height = '100%';
              v.style.zIndex = '2147483647';
              applyFit(v);
              if (!v.__byMetaHooked) {
                v.__byMetaHooked = true;
                v.addEventListener('loadedmetadata', function() { applyFit(v); });
              }
            }
            v.play().catch(function() {
              v.muted = true;
              v.play().catch(function() {});
            });
          });
        }
        setupVideos();
        if (!window.__byObserver) {
          window.__byObserver = new MutationObserver(setupVideos);
          window.__byObserver.observe(document.documentElement, {
            childList: true,
            subtree: true
          });
        }
      })();
    ''';
    try {
      await controller.runJavaScript(js);
    } catch (_) {
      // Ignore JS injection errors on restricted pages.
    }
  }

  void _togglePlayPause() {
    final vc = _videoController;
    if (vc == null || !vc.value.isInitialized) return;
    setState(() {
      if (vc.value.isPlaying) {
        vc.pause();
        _isPausedByUser = true;
      } else {
        vc.play();
        _isPausedByUser = false;
      }
    });
  }

  void _toggleMute() {
    final vc = _videoController;
    setState(() {
      _isMuted = !_isMuted;
      _preferredMuted = _isMuted;
    });
    vc?.setVolume(_isMuted ? 0.0 : 1.0);
    final web = _webController;
    if (web != null) {
      final cmd = _isMuted ? 'mute' : 'unMute';
      final jsMuted = _isMuted ? 'true' : 'false';
      web.runJavaScript('''
        (function() {
          document.querySelectorAll('video').forEach(function(v) {
            v.muted = $jsMuted;
          });
          document.querySelectorAll('iframe').forEach(function(f) {
            try {
              f.contentWindow.postMessage(
                JSON.stringify({ event: 'command', func: '$cmd', args: '' }),
                '*'
              );
            } catch (_) {}
          });
        })();
      ''').catchError((_) {});
    }
  }

  Future<void> _openExternalFallback() async {
    final raw = widget.videoUrl?.trim();
    if (raw == null || raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildBackdropImage() {
    if (widget.photoUrl != null && widget.photoUrl!.isNotEmpty) {
      return SizedBox.expand(
        child: Image.network(
          widget.photoUrl!,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildGradientFallback(),
        ),
      );
    }
    return _buildGradientFallback();
  }

  Widget _buildGradientFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.darkSlate, Color(0xFF2D2520)],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasVideo) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: widget.onDoubleTap,
        child: _buildBackdropImage(),
      );
    }

    if (!widget.isActive) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: widget.onDoubleTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildBackdropImage(),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 42,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_videoKind == MediaUrlKind.externalVideo) {
      if (kIsWeb || _hasError) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: widget.onDoubleTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildBackdropImage(),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _openExternalFallback,
                      icon: const Icon(Icons.play_arrow_rounded, size: 28),
                      label: const Text('Watch Video'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.saffronPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                    ),
                    if (_hasError) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _initMedia,
                        child: const Text(
                          'Retry In-App',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          if (_webController != null)
            SizedBox.expand(
              child: WebViewWidget(controller: _webController!),
            ),
          if (_isInitializing)
            Stack(
              fit: StackFit.expand,
              children: [
                _buildBackdropImage(),
                const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.saffronPrimary,
                  ),
                ),
              ],
            ),
          if (!_isInitializing && _webController != null)
            Positioned(
              top: 12,
              right: 12,
              child: GestureDetector(
                onTap: _toggleMute,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white30),
                  ),
                  child: Icon(
                    _isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    // Direct video playback via video_player
    final vc = _videoController;
    final isInitialized = vc != null && vc.value.isInitialized;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlayPause,
      onDoubleTap: widget.onDoubleTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (isInitialized)
            SizedBox.expand(
              child: ColoredBox(
                color: AppColors.templeStoneSurface,
                child: Builder(
                  builder: (context) {
                    final aspect = vc.value.aspectRatio > 0
                        ? vc.value.aspectRatio
                        : (9 / 16);
                    // Use BoxFit.contain so left/right video details are never
                    // cropped or stretched on tall phone screens.
                    return FittedBox(
                      fit: BoxFit.contain,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: 1000,
                        height: 1000 / aspect,
                        child: VideoPlayer(vc),
                      ),
                    );
                  },
                ),
              ),
            )
          else
            _buildBackdropImage(),
          if (_isInitializing)
            const Center(
              child: CircularProgressIndicator(
                color: AppColors.saffronPrimary,
              ),
            ),
          if (_hasError)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.white70,
                    size: 42,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Unable to stream video in-app',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        _errorMessage!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton(
                        onPressed: _initMedia,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.saffronPrimary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Retry'),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _openExternalFallback,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        child: const Text('Open Link'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (isInitialized && !vc.value.isPlaying)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          if (isInitialized)
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(150),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    _isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: _toggleMute,
                  tooltip: _isMuted ? 'Unmute' : 'Mute',
                ),
              ),
            ),
          if (isInitialized)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: VideoProgressIndicator(
                vc,
                allowScrubbing: false,
                colors: const VideoProgressColors(
                  playedColor: AppColors.saffronPrimary,
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
