import 'dart:io';

import 'package:dio/dio.dart';

import 'offline_store.dart';

class OfflineQueuedException implements Exception {
  const OfflineQueuedException();

  @override
  String toString() =>
      'Нет сети. Изменение сохранено локально и будет отправлено позже.';
}

bool isOfflineError(DioException error) {
  if (error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.sendTimeout ||
      error.type == DioExceptionType.receiveTimeout) {
    return true;
  }

  return error.error is SocketException;
}

String cacheKeyFor(RequestOptions options) {
  final query = Map<String, dynamic>.from(options.queryParameters)
    ..removeWhere((key, value) => value == null);
  final keys = query.keys.toList()..sort();
  final encoded = keys
      .map(
        (key) =>
            '${Uri.encodeQueryComponent(key)}='
            '${Uri.encodeQueryComponent('${query[key]}')}',
      )
      .join('&');

  return '${options.method}:${options.path}'
      '${encoded.isEmpty ? '' : '?$encoded'}';
}

class OfflineInterceptor extends Interceptor {
  OfflineInterceptor(this.store);

  final OfflineStore store;

  static const _skipKey = 'offline_skip';
  static const _cacheKey = 'offline_cache';
  static const _queueKey = 'offline_queue';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final options = response.requestOptions;

    if (options.extra[_skipKey] == true) {
      handler.next(response);
      return;
    }

    store.setOffline(false);

    try {
      if (options.method == 'GET' &&
          options.extra[_cacheKey] != false &&
          options.responseType == ResponseType.json &&
          response.statusCode != null &&
          response.statusCode! < 400) {
        await store.writeCache(
          cacheKeyFor(options),
          response.statusCode!,
          response.data,
        );
      } else if (options.method != 'GET' &&
          response.statusCode != null &&
          response.statusCode! < 400) {
        await store.clearCache();
      }
    } catch (_) {
      // Cache failures must never break a successful request.
    }

    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;

    if (options.extra[_skipKey] == true || !isOfflineError(err)) {
      handler.next(err);
      return;
    }

    store.setOffline(true);

    if (options.method == 'GET') {
      try {
        final cached = await store.readCache(cacheKeyFor(options));
        if (cached != null) {
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              data: cached.data,
              statusCode: cached.statusCode,
              extra: const {'offline_cached': true},
            ),
          );
          return;
        }
      } catch (_) {
        // Fall through to the original network error.
      }

      handler.next(err);
      return;
    }

    if (!_canQueue(options)) {
      handler.next(err);
      return;
    }

    try {
      await store.enqueue(
        method: options.method,
        path: options.path,
        query: options.queryParameters.isEmpty
            ? null
            : Map<String, dynamic>.from(options.queryParameters),
        body: options.data,
      );
    } catch (_) {
      handler.next(err);
      return;
    }

    if (options.extra[_queueKey] == true) {
      handler.resolve(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 202,
          data: options.data,
          extra: const {'offline_queued': true},
        ),
      );
      return;
    }

    handler.reject(
      DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: const OfflineQueuedException(),
        message: const OfflineQueuedException().toString(),
      ),
    );
  }

  bool _canQueue(RequestOptions options) {
    if (options.method == 'GET') {
      return false;
    }

    if (options.path.contains('/auth/') ||
        options.path.contains('/upload') ||
        options.data is FormData) {
      return false;
    }

    return true;
  }
}
