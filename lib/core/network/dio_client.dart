import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile_assignment/core/network/auth_interceptor.dart';

/// Base URL of the Coinranking v2 API.
const String kCoinrankingBaseUrl = 'https://api.coinranking.com/v2';

/// Connect and receive timeout applied to every request.
const Duration kRequestTimeout = Duration(seconds: 10);

/// Builds the single [Dio] instance the data sources share.
///
/// Timeouts are explicit (Dio's defaults are "wait forever"), the API key is
/// injected by [AuthInterceptor], and request logging exists only in debug
/// builds with the key header redacted.
Dio buildDioClient({String apiKey = kApiKey, bool enableLogging = kDebugMode}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: kCoinrankingBaseUrl,
      connectTimeout: kRequestTimeout,
      receiveTimeout: kRequestTimeout,
    ),
  );

  dio.interceptors.add(AuthInterceptor(apiKey: apiKey));
  if (enableLogging) {
    dio.interceptors.add(RedactingLogInterceptor());
  }
  return dio;
}

/// Debug-only request/response log that never prints the API key.
///
/// Dio's own [LogInterceptor] dumps the full header map, which would put the
/// key in logcat on every request (`security-baseline` M6).
class RedactingLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint(
      '→ ${options.method} ${options.uri} ${redactHeaders(options.headers)}',
    );
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint(
      '← ${response.statusCode} ${response.requestOptions.uri}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint(
      '✖ ${err.type.name} ${err.response?.statusCode ?? ''} '
      '${err.requestOptions.uri}',
    );
    handler.next(err);
  }
}

/// Replaces the value of the API key header with a fixed placeholder.
///
/// Pure and public so the redaction itself is unit-tested rather than trusted.
Map<String, dynamic> redactHeaders(Map<String, dynamic> headers) {
  return {
    for (final entry in headers.entries)
      entry.key: entry.key.toLowerCase() == kApiKeyHeader
          ? '***redacted***'
          : entry.value,
  };
}
