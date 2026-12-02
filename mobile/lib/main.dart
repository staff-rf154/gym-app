import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/api/dio_client.dart';
import 'core/offline/offline_controller.dart';
import 'core/offline/offline_providers.dart';
import 'core/offline/offline_store.dart';
import 'core/offline/offline_sync.dart';
import 'core/providers.dart';
import 'core/storage/secure_storage.dart';
import 'core/ui/app_navigator.dart';
import 'core/utils/timezone.dart';
import 'core/widgets/certificate_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initTimezones();
  final offlineStore = OfflineStore();
  try {
    await offlineStore.init();
  } catch (_) {
    // Offline storage is optional; the app still works online.
  }
  final apiClient = ApiClient(
    storage: SecureStorage(),
    offlineStore: offlineStore,
  );
  apiClient.certificatePrompt = (host, details) async {
    final context = appNavigatorKey.currentContext;
    if (context == null) {
      return false;
    }
    return showCertificateDialog(context, host: host, details: details);
  };
  await apiClient.init();
  final offlineController = OfflineController(
    store: offlineStore,
    syncService: OfflineSyncService(
      apiClient: apiClient,
      store: offlineStore,
    ),
  );
  unawaited(offlineController.start());
  runApp(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(apiClient),
        offlineStoreProvider.overrideWithValue(offlineStore),
        offlineControllerProvider.overrideWithValue(offlineController),
      ],
      child: const GymTrainerApp(),
    ),
  );
}
