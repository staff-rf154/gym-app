import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_trainer/core/offline/offline_interceptor.dart';

void main() {
  test('cacheKeyFor sorts query parameters and drops nulls', () {
    final options = RequestOptions(
      path: '/client/workouts',
      method: 'GET',
      queryParameters: {'to': '2026-11-17', 'from': '2026-11-01', 'x': null},
    );

    expect(
      cacheKeyFor(options),
      'GET:/client/workouts?from=2026-11-01&to=2026-11-17',
    );
  });

  test('cacheKeyFor omits the query string when empty', () {
    final options = RequestOptions(path: '/notifications', method: 'GET');

    expect(cacheKeyFor(options), 'GET:/notifications');
  });

  test('isOfflineError detects connection failures only', () {
    final connectionError = DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.connectionError,
    );
    final serverError = DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: 500,
      ),
    );

    expect(isOfflineError(connectionError), isTrue);
    expect(isOfflineError(serverError), isFalse);
  });
}
