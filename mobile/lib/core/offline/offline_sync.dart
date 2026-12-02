import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import '../api/dio_client.dart';
import '../storage/secure_storage.dart';
import 'offline_interceptor.dart';
import 'offline_store.dart';

class OfflineSyncService {
  OfflineSyncService({required this.apiClient, required this.store});

  final ApiClient apiClient;
  final OfflineStore store;

  Future<int> syncPending() async {
    final items = await store.pending();
    var synced = 0;

    for (final item in items) {
      try {
        await apiClient.dio.fetch<dynamic>(
          RequestOptions(
            path: item.path,
            method: item.method,
            baseUrl: apiClient.baseUrl,
            queryParameters: item.query,
            data: item.body,
            responseType: ResponseType.json,
            extra: const {'offline_skip': true},
            headers: item.body == null
                ? null
                : const {'Content-Type': 'application/json'},
          ),
        );
        await store.deletePending(item.id);
        synced++;
      } on DioException catch (error) {
        if (isOfflineError(error)) {
          break;
        }

        final status = error.response?.statusCode;
        final permanentlyRejected =
            status != null &&
            status != 401 &&
            status != 408 &&
            status != 429 &&
            status >= 400 &&
            status < 500;

        if (permanentlyRejected) {
          await store.deletePending(item.id);
        } else {
          await store.markAttempt(
            item.id,
            error.message ?? error.type.name,
          );
        }
      } catch (error) {
        await store.markAttempt(item.id, error.toString());
      }
    }

    if (synced > 0) {
      await store.clearCache();
    }
    await store.refreshPendingCount();
    return synced;
  }
}

@pragma('vm:entry-point')
void offlineSyncCallback() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final store = OfflineStore();
    try {
      await store.init();
      final apiClient = ApiClient(
        storage: SecureStorage(),
        offlineStore: store,
      );
      await apiClient.init();
      await OfflineSyncService(
        apiClient: apiClient,
        store: store,
      ).syncPending();
      return true;
    } catch (_) {
      return false;
    } finally {
      await store.close();
    }
  });
}
