import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/yatra_vlog_model.dart';

class MiniPlayerState {
  final YatraVlogModel? activeVlog;
  final List<YatraVlogModel> relatedVlogs;

  const MiniPlayerState({
    this.activeVlog,
    this.relatedVlogs = const [],
  });

  bool get isVisible => activeVlog != null;
}

class MiniPlayerController extends Notifier<MiniPlayerState> {
  @override
  MiniPlayerState build() => const MiniPlayerState();

  void minimize(YatraVlogModel vlog, List<YatraVlogModel> related) {
    state = MiniPlayerState(activeVlog: vlog, relatedVlogs: related);
  }

  void dismiss() {
    state = const MiniPlayerState();
  }
}

final miniPlayerProvider =
    NotifierProvider<MiniPlayerController, MiniPlayerState>(
  MiniPlayerController.new,
);
