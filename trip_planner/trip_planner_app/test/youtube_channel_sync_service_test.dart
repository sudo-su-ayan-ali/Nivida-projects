import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/features/community/data/services/youtube_channel_sync_service.dart';

void main() {
  group('YoutubeChannelSyncService.parseIsoDurationSeconds', () {
    test('parses seconds, minutes, and hours accurately', () {
      expect(YoutubeChannelSyncService.parseIsoDurationSeconds('PT45S'), 45);
      expect(YoutubeChannelSyncService.parseIsoDurationSeconds('PT1M45S'), 105);
      expect(YoutubeChannelSyncService.parseIsoDurationSeconds('PT2M0S'), 120);
      expect(YoutubeChannelSyncService.parseIsoDurationSeconds('PT5M12S'), 312);
      expect(
        YoutubeChannelSyncService.parseIsoDurationSeconds('PT1H2M10S'),
        3730,
      );
      expect(YoutubeChannelSyncService.parseIsoDurationSeconds('invalid'), 0);
    });
  });

  group('YoutubeChannelSyncService.extractChannelIdentifier', () {
    test('normalizes @handle, channel ID, and full YouTube URLs', () {
      expect(
        YoutubeChannelSyncService.extractChannelIdentifier('@BharatYatra'),
        '@BharatYatra',
      );
      expect(
        YoutubeChannelSyncService.extractChannelIdentifier('BharatYatra'),
        '@BharatYatra',
      );
      expect(
        YoutubeChannelSyncService.extractChannelIdentifier(
          'https://www.youtube.com/@BharatYatra/videos',
        ),
        '@BharatYatra',
      );
      expect(
        YoutubeChannelSyncService.extractChannelIdentifier(
          'https://www.youtube.com/channel/UC1234567890',
        ),
        'UC1234567890',
      );
      expect(
        YoutubeChannelSyncService.extractChannelIdentifier('UC1234567890'),
        'UC1234567890',
      );
    });
  });
}
