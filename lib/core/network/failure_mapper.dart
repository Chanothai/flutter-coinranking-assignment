import 'dart:io';

import 'package:dio/dio.dart';
import 'package:mobile_assignment/core/network/failure.dart';

/// Maps any error thrown while talking to Coinranking onto the [Failure]
/// taxonomy of DECISIONS.md D4.
///
/// Idempotent: passing a [Failure] (or a [DioException] wrapping one, which is
/// how interceptors reject a request) returns it unchanged, so it is safe to
/// call at every layer boundary.
Failure mapError(Object error) {
  if (error is Failure) return error;
  if (error is DioException) return _mapDioException(error);
  if (error is FormatException || error is TypeError) {
    return const ParsingFailure();
  }
  return const UnknownFailure();
}

Failure _mapDioException(DioException exception) {
  final wrapped = exception.error;
  if (wrapped is Failure) return wrapped;

  switch (exception.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
    case DioExceptionType.connectionError:
      return const NetworkFailure();
    case DioExceptionType.badCertificate:
      return const NetworkFailure();
    case DioExceptionType.badResponse:
      return _mapStatusCode(exception.response?.statusCode);
    case DioExceptionType.cancel:
      return const UnknownFailure();
    case DioExceptionType.unknown:
      // Dio funnels socket-level problems and decoding problems through
      // `unknown`; separate the two so a dropped connection is not reported as
      // a bug in our parsing.
      if (wrapped is SocketException) return const NetworkFailure();
      if (wrapped is FormatException || wrapped is TypeError) {
        return const ParsingFailure();
      }
      return const UnknownFailure();
  }
}

Failure _mapStatusCode(int? statusCode) {
  if (statusCode == null) return const UnknownFailure();
  if (statusCode == HttpStatus.tooManyRequests) return const RateLimitFailure();
  if (statusCode >= 500) return const ServerFailure();
  if (statusCode >= 400) return const ClientFailure();
  return const UnknownFailure();
}
