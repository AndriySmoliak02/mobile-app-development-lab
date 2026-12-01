import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiException', () {
    test('stores message and uses expected default metadata', () {
      const exception = ApiException('Something went wrong');

      expect(exception, isA<Exception>());
      expect(exception.message, 'Something went wrong');
      expect(exception.statusCode, isNull);
      expect(exception.isNetworkError, isFalse);
      expect(exception.toString(), 'Something went wrong');
    });

    test('stores optional statusCode and isNetworkError flag', () {
      const httpError = ApiException('Unauthorized access', statusCode: 401);
      const networkError = ApiException(
        'Request timed out',
        isNetworkError: true,
      );

      expect(httpError.statusCode, 401);
      expect(httpError.isNetworkError, isFalse);
      expect(networkError.statusCode, isNull);
      expect(networkError.isNetworkError, isTrue);
    });
  });
}
