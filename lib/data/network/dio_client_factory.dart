import 'package:dio/dio.dart';

abstract final class DioClientFactory {
  static const String defaultBaseUrl =
      'https://6b0ec3e99c7de9cee406cecc.mockapi.io';
  static const Duration defaultTimeout = Duration(seconds: 10);

  static Dio create({
    String baseUrl = defaultBaseUrl,
    Duration timeout = defaultTimeout,
  }) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: timeout,
        receiveTimeout: timeout,
        sendTimeout: timeout,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
  }
}
