import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'offline_controller.dart';
import 'offline_store.dart';

final offlineStoreProvider = Provider<OfflineStore>(
  (ref) => throw UnimplementedError('offlineStoreProvider is not overridden'),
);

final offlineControllerProvider = Provider<OfflineController>(
  (ref) =>
      throw UnimplementedError('offlineControllerProvider is not overridden'),
);
