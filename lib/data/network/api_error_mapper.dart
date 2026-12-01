import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_app/domain/exceptions/api_exception.dart';

abstract final class ApiErrorMapper {
  static ApiException fromStatusCode(int? statusCode) {
    if (statusCode == null) {
      return const ApiException('Unexpected server response (unknown).');
    }
    if (statusCode >= 500 && statusCode <= 599) {
      return ApiException(
        'Server error ($statusCode). Please try again later.',
        statusCode: statusCode,
      );
    }
    return switch (statusCode) {
      400 => const ApiException(
        'Invalid request data. Please check your input.',
        statusCode: 400,
      ),
      401 => const ApiException(
        'Unauthorized. Please log in again.',
        statusCode: 401,
      ),
      403 => const ApiException(
        'Access denied for this resource.',
        statusCode: 403,
      ),
      404 => const ApiException(
        'Requested data was not found on the server.',
        statusCode: 404,
      ),
      _ => ApiException(
        'Unexpected server response ($statusCode).',
        statusCode: statusCode,
      ),
    };
  }

  static ApiException fromDioException(DioException error) {
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => const ApiException(
        'Request timed out. Please try again.',
        isNetworkError: true,
      ),
      DioExceptionType.connectionError => const ApiException(
        'No internet connection or server unreachable.',
        isNetworkError: true,
      ),
      DioExceptionType.badCertificate => const ApiException(
        'Secure connection to server failed.',
        isNetworkError: true,
      ),
      DioExceptionType.cancel => const ApiException('Request was cancelled.'),
      DioExceptionType.badResponse => fromStatusCode(
        error.response?.statusCode,
      ),
      DioExceptionType.unknown =>
        error.error is SocketException
            ? const ApiException(
                'No internet connection or server unreachable.',
                isNetworkError: true,
              )
            : const ApiException(
                'Unexpected network error. Please try again.',
                isNetworkError: true,
              ),
    };
  }

  static ApiException fromError(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) return fromDioException(error);
    if (error is FormatException) {
      return const ApiException('Failed to parse server response.');
    }
    return const ApiException('Unexpected error while contacting server.');
  }
}
