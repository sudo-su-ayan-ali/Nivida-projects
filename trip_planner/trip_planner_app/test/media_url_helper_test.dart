import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/core/utils/media_url_helper.dart';

void main() {
  group('MediaUrlHelper.classify', () {
    test('identifies direct video URLs', () {
      expect(
        MediaUrlHelper.classify('https://example.com/reel.mp4'),
        MediaUrlKind.directVideo,
      );
      expect(
        MediaUrlHelper.classify('https://cdn.example.com/clip.mov?token=123'),
        MediaUrlKind.directVideo,
      );
    });

    test('identifies external video platform links', () {
      expect(
        MediaUrlHelper.classify('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        MediaUrlKind.externalVideo,
      );
      expect(
        MediaUrlHelper.classify('https://youtu.be/dQw4w9WgXcQ'),
        MediaUrlKind.externalVideo,
      );
      expect(
        MediaUrlHelper.classify('https://www.instagram.com/reel/ABC123/'),
        MediaUrlKind.externalVideo,
      );
    });

    test('identifies image URLs as fallback', () {
      expect(
        MediaUrlHelper.classify('https://images.unsplash.com/photo-1544735716.jpg'),
        MediaUrlKind.image,
      );
    });
  });

  group('MediaUrlHelper.deriveThumbnailUrl', () {
    test('derives YouTube thumbnail from watch, shorts, and youtu.be URLs', () {
      expect(
        MediaUrlHelper.deriveThumbnailUrl('https://www.youtube.com/watch?v=abc123XYZ'),
        'https://img.youtube.com/vi/abc123XYZ/hqdefault.jpg',
      );
      expect(
        MediaUrlHelper.deriveThumbnailUrl('https://youtu.be/abc123XYZ'),
        'https://img.youtube.com/vi/abc123XYZ/hqdefault.jpg',
      );
      expect(
        MediaUrlHelper.deriveThumbnailUrl('https://www.youtube.com/shorts/abc123XYZ'),
        'https://img.youtube.com/vi/abc123XYZ/hqdefault.jpg',
      );
    });

    test('returns null for non-YouTube URLs', () {
      expect(
        MediaUrlHelper.deriveThumbnailUrl('https://example.com/video.mp4'),
        isNull,
      );
    });
  });

  group('MediaUrlHelper.buildEmbedUrl', () {
    test('converts YouTube links into embed URLs', () {
      expect(
        MediaUrlHelper.buildEmbedUrl('https://www.youtube.com/watch?v=abc123XYZ'),
        'https://www.youtube-nocookie.com/embed/abc123XYZ?autoplay=1&playsinline=1&mute=1&controls=1&modestbranding=1&iv_load_policy=3&loop=1&playlist=abc123XYZ&rel=0',
      );
      expect(
        MediaUrlHelper.buildEmbedUrl('https://www.youtube.com/shorts/abc123XYZ'),
        'https://www.youtube-nocookie.com/embed/abc123XYZ?autoplay=1&playsinline=1&mute=1&controls=1&modestbranding=1&iv_load_policy=3&loop=1&playlist=abc123XYZ&rel=0',
      );
    });

    test('converts Instagram reel links into embed URLs', () {
      expect(
        MediaUrlHelper.buildEmbedUrl('  https://www.instagram.com/reel/ABC123/  '),
        'https://www.instagram.com/reel/ABC123/embed/',
      );
    });
  });

  group('MediaUrlHelper.resolveMediaUrls', () {
    test('resolves video link stored in photoUrl and derives thumbnail', () {
      final resolved = MediaUrlHelper.resolveMediaUrls(
        rawPhotoUrl: 'https://youtu.be/abc123XYZ',
      );
      expect(resolved.videoUrl, 'https://youtu.be/abc123XYZ');
      expect(
        resolved.photoUrl,
        'https://img.youtube.com/vi/abc123XYZ/hqdefault.jpg',
      );
    });

    test('treats extensionless CDN URLs as video when isReel is true', () {
      final resolved = MediaUrlHelper.resolveMediaUrls(
        rawPhotoUrl: 'https://cdn.example.com/stream/12345',
        isReel: true,
      );
      expect(resolved.videoUrl, 'https://cdn.example.com/stream/12345');
      expect(resolved.photoUrl, isNull);
    });
  });

  group('MediaUrlHelper.guessAspectRatio', () {
    test('guesses portrait 9:16 for Instagram Reels and YouTube Shorts', () {
      expect(
        MediaUrlHelper.guessAspectRatio(
          videoUrl: 'https://www.instagram.com/reel/ABC123/',
        ),
        closeTo(9 / 16, 0.001),
      );
      expect(
        MediaUrlHelper.guessAspectRatio(
          videoUrl: 'https://www.youtube.com/shorts/abc123XYZ',
        ),
        closeTo(9 / 16, 0.001),
      );
    });

    test('guesses 4:5 for Instagram posts and 16:9 for standard YouTube', () {
      expect(
        MediaUrlHelper.guessAspectRatio(
          videoUrl: 'https://www.instagram.com/p/XYZ789/',
        ),
        closeTo(4 / 5, 0.001),
      );
      expect(
        MediaUrlHelper.guessAspectRatio(
          videoUrl: 'https://www.youtube.com/watch?v=abc123XYZ',
        ),
        closeTo(16 / 9, 0.001),
      );
    });
  });

  group('MediaUrlHelper.isLongYouTubeVideo', () {
    test('returns true for standard YouTube watch, youtu.be, and live URLs', () {
      expect(
        MediaUrlHelper.isLongYouTubeVideo('https://www.youtube.com/watch?v=abc123XYZ'),
        isTrue,
      );
      expect(
        MediaUrlHelper.isLongYouTubeVideo('https://youtu.be/abc123XYZ'),
        isTrue,
      );
      expect(
        MediaUrlHelper.isLongYouTubeVideo('https://www.youtube.com/live/abc123XYZ'),
        isTrue,
      );
    });

    test('returns false for YouTube Shorts and Instagram links', () {
      expect(
        MediaUrlHelper.isLongYouTubeVideo('https://www.youtube.com/shorts/abc123XYZ'),
        isFalse,
      );
      expect(
        MediaUrlHelper.isLongYouTubeVideo('https://www.instagram.com/reel/ABC123/'),
        isFalse,
      );
    });
  });
}
