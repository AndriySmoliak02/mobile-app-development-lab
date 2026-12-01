import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_app/data/network/api_error_mapper.dart';
import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final requestOptions = RequestOptions(path: '/routines');

  group('ApiErrorMapper.fromStatusCode', () {
    test('maps client, server, and unknown status codes clearly', () {
      expect(
        ApiErrorMapper.fromStatusCode(400),
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 400)
            .having((e) => e.message, 'message', contains('Invalid request')),
      );
      expect(ApiErrorMapper.fromStatusCode(401).statusCode, 401);
      expect(ApiErrorMapper.fromStatusCode(403).statusCode, 403);
      expect(
        ApiErrorMapper.fromStatusCode(404),
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 404)
            .having((e) => e.message, 'message', contains('not found')),
      );
      expect(
        ApiErrorMapper.fromStatusCode(503),
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 503)
            .having((e) => e.message, 'message', contains('503')),
      );
      expect(
        ApiErrorMapper.fromStatusCode(418),
        isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 418)
            .having((e) => e.message, 'message', contains('418')),
      );
      expect(ApiErrorMapper.fromStatusCode(null).statusCode, isNull);
    });
  });

  group('ApiErrorMapper.fromDioException', () {
    test('maps timeout variants to network ApiException', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ]) {
        final mapped = ApiErrorMapper.fromDioException(
          DioException(requestOptions: requestOptions, type: type),
        );
        expect(mapped.isNetworkError, isTrue);
        expect(mapped.message, contains('timed out'));
      }
    });

    test('maps connectionError, badCertificate, cancel, and badResponse', () {
      final connectionErr = ApiErrorMapper.fromDioException(
        DioException(
          requestOptions: requestOptions,
          type: DioExceptionType.connectionError,
        ),
      );
      expect(connectionErr.isNetworkError, isTrue);
      expect(connectionErr.message, contains('No internet'));

      final certErr = ApiErrorMapper.fromDioException(
        DioException(
          requestOptions: requestOptions,
          type: DioExceptionType.badCertificate,
        ),
      );
      expect(certErr.isNetworkError, isTrue);

      final cancelErr = ApiErrorMapper.fromDioException(
        DioException(
          requestOptions: requestOptions,
          type: DioExceptionType.cancel,
        ),
      );
      expect(cancelErr.isNetworkError, isFalse);
      expect(cancelErr.message, contains('cancelled'));

      final badResp = ApiErrorMapper.fromDioException(
        DioException.badResponse(
          statusCode: 500,
          requestOptions: requestOptions,
          response: Response<void>(
            requestOptions: requestOptions,
            statusCode: 500,
          ),
        ),
      );
      expect(badResp.statusCode, 500);
      expect(badResp.isNetworkError, isFalse);
    });

    test('maps unknown DioException with and without SocketException', () {
      final socketErr = ApiErrorMapper.fromDioException(
        DioException(
          requestOptions: requestOptions,
          error: const SocketException('unreachable'),
        ),
      );
      expect(socketErr.isNetworkError, isTrue);
      expect(socketErr.message, contains('No internet'));

      final genericUnknown = ApiErrorMapper.fromDioException(
        DioException(requestOptions: requestOptions),
      );
      expect(genericUnknown.isNetworkError, isTrue);
      expect(genericUnknown.message, contains('Unexpected network error'));
    });
  });

  group('ApiErrorMapper.fromError', () {
    test('handles ApiException, FormatException, and generic errors', () {
      const existing = ApiException('Already mapped', statusCode: 400);
      expect(ApiErrorMapper.fromError(existing), same(existing));

      final formatErr = ApiErrorMapper.fromError(
        const FormatException('bad json'),
      );
      expect(formatErr.message, contains('parse'));

      final fallback = ApiErrorMapper.fromError(StateError('boom'));
      expect(fallback.message, contains('Unexpected error'));
    });
  });
}
