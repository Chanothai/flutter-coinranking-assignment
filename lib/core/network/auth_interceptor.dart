import 'package:dio/dio.dart';
import 'package:mobile_assignment/core/network/failure.dart';

/// Header Coinranking authenticates every v2 request with.
const String kApiKeyHeader = 'x-access-token';

/// Compile-time API key, supplied as
/// `--dart-define=COINRANKING_API_KEY=<key>`.
///
/// It is deliberately the only place the key exists in the codebase: never a
/// literal, never a file (`security-baseline` M1).
const String kApiKey = String.fromEnvironment('COINRANKING_API_KEY');

/// Attaches the Coinranking API key to every outgoing request.
///
/// When the key is absent the request is rejected before it leaves the device
/// and surfaces as a [ClientFailure], which the UI renders as "add your API
/// key" rather than a generic error. Coinranking answers key-less traffic with
/// an occasional success and an immediate HTTP 429 afterwards, so failing fast
/// gives a reviewer who forgot `--dart-define` a stable, honest message instead
/// of a flaky one (DECISIONS.md D12).
class AuthInterceptor extends Interceptor {
  const AuthInterceptor({required this.apiKey});

  /// The key to send. Injected rather than read from the environment inside
  /// the interceptor so the empty-key branch is testable.
  final String apiKey;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    if (apiKey.isEmpty) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: const ClientFailure(),
          message: 'Missing COINRANKING_API_KEY dart-define.',
        ),
      );
      return;
    }
    options.headers[kApiKeyHeader] = apiKey;
    handler.next(options);
  }
}
