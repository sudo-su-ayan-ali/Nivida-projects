import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/features/discovery/domain/models/yatra_vlog_model.dart';
import 'package:trip_planner_app/features/discovery/presentation/controllers/mini_player_controller.dart';
import 'package:trip_planner_app/features/social/data/services/social_features_service.dart';
import 'package:trip_planner_app/features/social/data/services/social_profile_service.dart';

void main() {
  test('MiniPlayerController minimizes and dismisses active vlog', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final vlog = YatraVlogModel.curatedVlogs.first;
    final notifier = container.read(miniPlayerProvider.notifier);

    expect(container.read(miniPlayerProvider).isVisible, isFalse);

    notifier.minimize(vlog, YatraVlogModel.curatedVlogs);
    expect(container.read(miniPlayerProvider).isVisible, isTrue);
    expect(container.read(miniPlayerProvider).activeVlog?.id, vlog.id);

    notifier.dismiss();
    expect(container.read(miniPlayerProvider).isVisible, isFalse);
  });

  test('PublicCreatorProfile formats handle and copyWith updates follow state', () {
    final profile = PublicCreatorProfile.fromJson({
      'id': 'user-1',
      'username': 'yatri_arjun',
      'full_name': 'Arjun Mehta',
      'home_city': 'Ahmedabad',
    }, followersCount: 10, followingCount: 5);

    expect(profile.handle, '@yatri_arjun');
    expect(profile.followersCount, 10);

    final followed = profile.copyWith(isFollowing: true, followersCount: 11);
    expect(followed.isFollowing, isTrue);
    expect(followed.followersCount, 11);
  });

  test('SocialFeaturesService exposes curated multi-day yatra playlists', () {
    expect(SocialFeaturesService.curatedPlaylists, isNotEmpty);
    expect(SocialFeaturesService.curatedPlaylists.first.items, isNotEmpty);
  });
}
