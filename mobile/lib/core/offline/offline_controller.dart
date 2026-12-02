import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:workmanager/workmanager.dart';

import 'offline_store.dart';
import 'offline_sync.dart';

class OfflineController {
  OfflineController({
    required this.store,
    required this.syncService,
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  static const _taskName = 'gym-offline-sync';

  final OfflineStore store;
  final OfflineSyncService syncService;
  final Connectivity _connectivity;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool _syncing = false;

  Future<void> start() async {
    try {
      await Workmanager().initialize(offlineSyncCallback);
      await Workmanager().registerPeriodicTask(
        _taskName,
        _taskName,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (_) {
      // Background scheduling is best-effort; foreground sync still works.
    }

    try {
      final results = await _connectivity.checkConnectivity();
      await _apply(results);
      _subscription = _connectivity.onConnectivityChanged.listen(_apply);
    } catch (_) {
      // Without connectivity events the app still caches responses.
    }
  }

  Future<void> _apply(List<ConnectivityResult> results) async {
    final online = results.any(
      (result) => result != ConnectivityResult.none,
    );

    if (!online) {
      store.setOffline(true);
      return;
    }

    store.setOffline(false);
    await syncNow();
  }

  Future<int> syncNow() async {
    if (_syncing) {
      return 0;
    }

    _syncing = true;
    try {
      return await syncService.syncPending();
    } finally {
      _syncing = false;
    }
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
