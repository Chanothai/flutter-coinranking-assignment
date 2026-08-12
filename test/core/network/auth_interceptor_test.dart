import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/auth_interceptor.dart';
import 'package:mobile_assignment/core/network/dio_client.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/network/failure_mapper.dart';

/// Stand-in for the real key; short and obviously fake on purpose.
const String _fakeKey = 'fake-token';

/// Captures whichever branch the interceptor took, without a network call.
class _RecordingHandler extends RequestInterceptorHandler {
  RequestOptions? passed;
  DioException? rejected;

  @override
  void next(RequestOptions requestOptions) => passed = requestOptions;

  @override
  void reject(
    DioException error, [
    bool callFollowingErrorInterceptor = false,
  ]) {
    rejected = error;
  }
}

void main() {
  group('AuthInterceptor', () {
    test('adds the access token header when a key is configured', () {
      final handler = _RecordingHandler();
      const AuthInterceptor(
        apiKey: _fakeKey,
      ).onRequest(RequestOptions(path: '/coins'), handler);

      expect(handler.passed?.headers[kApiKeyHeader], _fakeKey);
      expect(handler.rejected, isNull);
    });

    test('rejects the request with a client failure when no key was '
        'supplied', () {
      final handler = _RecordingHandler();
      const AuthInterceptor(
        apiKey: '',
      ).onRequest(RequestOptions(path: '/coins'), handler);

      expect(handler.passed, isNull);
      expect(mapError(handler.rejected!), const ClientFailure());
    });

    test('never sends an empty header value that the API would throttle', () {
      final handler = _RecordingHandler();
      const AuthInterceptor(
        apiKey: '',
      ).onRequest(RequestOptions(path: '/coins'), handler);

      expect(handler.passed?.headers.containsKey(kApiKeyHeader), isNot(true));
    });
  });

  group('redactHeaders', () {
    test('replaces the api key value so debug logs cannot leak it', () {
      final redacted = redactHeaders({
        kApiKeyHeader: _fakeKey,
        'accept': 'application/json',
      });

      expect(redacted[kApiKeyHeader], isNot(_fakeKey));
      expect(redacted['accept'], 'application/json');
    });

    test('redacts the header whatever its casing', () {
      final redacted = redactHeaders({'X-Access-Token': _fakeKey});

      expect(redacted['X-Access-Token'], isNot(_fakeKey));
    });
  });

  group('buildDioClient', () {
    test('configures the Coinranking base url and ten second timeouts', () {
      final dio = buildDioClient(apiKey: _fakeKey, enableLogging: false);

      expect(dio.options.baseUrl, 'https://api.coinranking.com/v2');
      expect(dio.options.connectTimeout, const Duration(seconds: 10));
      expect(dio.options.receiveTimeout, const Duration(seconds: 10));
    });

    test('installs the auth interceptor and, with logging off, no logger', () {
      final dio = buildDioClient(apiKey: _fakeKey, enableLogging: false);

      expect(dio.interceptors.whereType<AuthInterceptor>(), hasLength(1));
      expect(dio.interceptors.whereType<RedactingLogInterceptor>(), isEmpty);
    });

    test('installs the redacting logger in debug builds by default', () {
      // Tests run in debug mode, so the default enables logging.
      final dio = buildDioClient(apiKey: _fakeKey);

      expect(
        dio.interceptors.whereType<RedactingLogInterceptor>(),
        hasLength(1),
      );
    });
  });
}
