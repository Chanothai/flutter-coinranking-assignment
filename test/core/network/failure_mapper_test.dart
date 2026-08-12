import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_assignment/core/network/failure.dart';
import 'package:mobile_assignment/core/network/failure_mapper.dart';

final _request = RequestOptions(path: '/coins');

DioException _dioError(
  DioExceptionType type, {
  int? statusCode,
  Object? error,
}) {
  return DioException(
    requestOptions: _request,
    type: type,
    error: error,
    response: statusCode == null
        ? null
        : Response<dynamic>(requestOptions: _request, statusCode: statusCode),
  );
}

void main() {
  group('mapError', () {
    test('maps HTTP 429 to a rate limit failure', () {
      expect(
        mapError(_dioError(DioExceptionType.badResponse, statusCode: 429)),
        const RateLimitFailure(),
      );
    });

    test('maps a connect timeout to a network failure', () {
      expect(
        mapError(_dioError(DioExceptionType.connectionTimeout)),
        const NetworkFailure(),
      );
    });

    test('maps a receive timeout to a network failure', () {
      expect(
        mapError(_dioError(DioExceptionType.receiveTimeout)),
        const NetworkFailure(),
      );
    });

    test('maps a connection error to a network failure', () {
      expect(
        mapError(_dioError(DioExceptionType.connectionError)),
        const NetworkFailure(),
      );
    });

    test('maps a socket exception surfaced as unknown to a network '
        'failure', () {
      expect(
        mapError(
          _dioError(
            DioExceptionType.unknown,
            error: const SocketException('closed'),
          ),
        ),
        const NetworkFailure(),
      );
    });

    test('maps HTTP 500 to a server failure', () {
      expect(
        mapError(_dioError(DioExceptionType.badResponse, statusCode: 500)),
        const ServerFailure(),
      );
    });

    test('maps HTTP 401 to a client failure so the key message can be '
        'shown', () {
      expect(
        mapError(_dioError(DioExceptionType.badResponse, statusCode: 401)),
        const ClientFailure(),
      );
    });

    test('maps HTTP 404 to a client failure', () {
      expect(
        mapError(_dioError(DioExceptionType.badResponse, statusCode: 404)),
        const ClientFailure(),
      );
    });

    test('maps a decoding error to a parsing failure', () {
      expect(
        mapError(const FormatException('bad json')),
        const ParsingFailure(),
      );
    });

    test('maps a cancelled request to an unknown failure', () {
      expect(
        mapError(_dioError(DioExceptionType.cancel)),
        const UnknownFailure(),
      );
    });

    test('maps an unrecognised error to an unknown failure', () {
      expect(mapError(Exception('boom')), const UnknownFailure());
    });

    test('returns an already mapped failure unchanged', () {
      expect(mapError(const RateLimitFailure()), const RateLimitFailure());
    });

    test('unwraps a failure an interceptor attached to the dio error', () {
      expect(
        mapError(
          _dioError(DioExceptionType.unknown, error: const ClientFailure()),
        ),
        const ClientFailure(),
      );
    });
  });
}
