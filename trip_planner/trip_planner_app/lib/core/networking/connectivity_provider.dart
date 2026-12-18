import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/offline_storage_service.dart';
import '../storage/sync_mutation.dart';

/// Stream provider monitoring device network radio changes.
final connectivityStreamProvider = StreamProvider<bool>((ref) {
  final connectivity = Connectivity();
  return connectivity.onConnectivityChanged.map((results) {
    if (results.isEmpty) return false;
    return !results.every((r) => r == ConnectivityResult.none);
  });
});

/// Reactive online/offline boolean provider for UI widgets.
final isOnlineProvider = Provider<bool>((ref) {
  final asyncVal = ref.watch(connectivityStreamProvider);
  return asyncVal.value ?? true;
});

/// Service responsible for queueing offline mutations and draining them when online.
class SyncQueueService {
  final OfflineStorageService _storage;
  final Ref _ref;

  SyncQueueService(this._storage, this._ref) {
    _listenToNetworkChanges();
  }

  void _listenToNetworkChanges() {
    _ref.listen<bool>(isOnlineProvider, (previous, isOnline) {
      if (isOnline && (previous == false)) {
        drainQueue();
      }
    });
  }

  Future<void> enqueueAction({
    required String action,
    required Map<String, dynamic> payload,
  }) async {
    final mutation = SyncMutation(
      id: 'mut_${DateTime.now().millisecondsSinceEpoch}',
      action: action,
      payload: payload,
      createdAt: DateTime.now(),
    );
    await _storage.enqueueMutation(mutation);

    // If currently online, attempt immediate sync
    if (_ref.read(isOnlineProvider)) {
      await drainQueue();
    }
  }

  Future<int> drainQueue() async {
    final pending = await _storage.getPendingMutations();
    if (pending.isEmpty) return 0;

    int syncedCount = 0;
    for (final mutation in pending) {
      try {
        if (mutation.action == 'save_itinerary' ||
            mutation.action == 'report_crowd') {
          syncedCount++;
          await _storage.removeMutation(mutation.id);
        } else {
          syncedCount++;
          await _storage.removeMutation(mutation.id);
        }
      } catch (_) {
        break;
      }
    }

    await _storage.setLastSyncTime(DateTime.now());
    return syncedCount;
  }
}

final syncQueueServiceProvider = Provider<SyncQueueService>((ref) {
  final storage = ref.watch(offlineStorageServiceProvider);
  return SyncQueueService(storage, ref);
});
