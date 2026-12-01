import 'package:dio/dio.dart';
import 'package:flutter_app/data/models/routine_dto.dart';
import 'package:flutter_app/data/network/dio_client_factory.dart';
import 'package:flutter_app/data/network/routine_api_client.dart';
import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late MockDio mockDio;
  late RoutineApiClient client;
  final requestOptions = RequestOptions(path: RoutineApiClient.routinesPath);

  const sampleDto = RoutineDto(
    id: '1',
    time: '07:00 AM',
    title: 'Morning Wakeup',
    subtitle: 'Coffee ON',
    icon: 'wb_sunny',
    isActive: true,
  );

  setUp(() {
    mockDio = MockDio();
    client = RoutineApiClient(mockDio);
  });

  group('DioClientFactory', () {
    test('configures baseUrl, timeouts, and JSON headers by default', () {
      final dio = DioClientFactory.create();

      expect(dio.options.baseUrl, DioClientFactory.defaultBaseUrl);
      expect(dio.options.connectTimeout, DioClientFactory.defaultTimeout);
      expect(dio.options.receiveTimeout, DioClientFactory.defaultTimeout);
      expect(dio.options.sendTimeout, DioClientFactory.defaultTimeout);
      expect(dio.options.headers['Accept'], 'application/json');
      expect(dio.options.headers['Content-Type'], 'application/json');

      dio.close(force: true);
    });
  });

  group('RoutineApiClient', () {
    test(
      'fetchRoutines parses valid 200 JSON list into RoutineDto items',
      () async {
        when(() => mockDio.get<dynamic>(RoutineApiClient.routinesPath))
            .thenAnswer(
              (_) async => Response<dynamic>(
                requestOptions: requestOptions,
                statusCode: 200,
                data: [
                  {
                    'id': '1',
                    'time': '07:00 AM',
                    'title': 'Morning Wakeup',
                    'subtitle': 'Coffee ON',
                    'icon': 'wb_sunny',
                    'isActive': true,
                  },
                ],
              ),
            );

        final result = await client.fetchRoutines();

        expect(result, [sampleDto]);
      },
    );

    test(
      'fetchRoutines maps non-2xx, DioException, and malformed payload',
      () async {
        when(() => mockDio.get<dynamic>(RoutineApiClient.routinesPath))
            .thenAnswer(
              (_) async => Response<dynamic>(
                requestOptions: requestOptions,
                statusCode: 500,
              ),
            );
        await expectLater(
          client.fetchRoutines(),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 500)),
        );

        when(() => mockDio.get<dynamic>(RoutineApiClient.routinesPath))
            .thenThrow(
              DioException(
                requestOptions: requestOptions,
                type: DioExceptionType.connectionTimeout,
              ),
            );
        await expectLater(
          client.fetchRoutines(),
          throwsA(
            isA<ApiException>().having((e) => e.isNetworkError, 'net', true),
          ),
        );

        when(() => mockDio.get<dynamic>(RoutineApiClient.routinesPath))
            .thenAnswer(
              (_) async => Response<dynamic>(
                requestOptions: requestOptions,
                statusCode: 200,
                data: {'unexpected': 'object'},
              ),
            );
        await expectLater(
          client.fetchRoutines(),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'msg',
              contains('parse'),
            ),
          ),
        );
      },
    );

    test(
      'createRoutine sends POST without id and returns created DTO',
      () async {
        const unsaved = RoutineDto(
          id: 'local_1',
          time: '08:30 AM',
          title: 'Standup',
          subtitle: 'Office Light ON',
          icon: 'device_hub',
          isActive: true,
        );

        when(
          () => mockDio.post<dynamic>(
            RoutineApiClient.routinesPath,
            data: unsaved.toJson(),
          ),
        ).thenAnswer(
          (_) async => Response<dynamic>(
            requestOptions: requestOptions,
            statusCode: 201,
            data: {
              'id': '99',
              'time': '08:30 AM',
              'title': 'Standup',
              'subtitle': 'Office Light ON',
              'icon': 'device_hub',
              'isActive': true,
            },
          ),
        );

        final created = await client.createRoutine(unsaved);

        expect(created.id, '99');
        expect(created.title, 'Standup');
        verify(
          () => mockDio.post<dynamic>(
            RoutineApiClient.routinesPath,
            data: unsaved.toJson(),
          ),
        ).called(1);
      },
    );

    test(
      'updateRoutine sends PUT to resource id and returns updated DTO',
      () async {
        final updatedDto = RoutineDto(
          id: sampleDto.id,
          time: sampleDto.time,
          title: 'Updated Wakeup',
          subtitle: sampleDto.subtitle,
          icon: sampleDto.icon,
          isActive: false,
        );

        when(
          () => mockDio.put<dynamic>('/routines/1', data: updatedDto.toJson()),
        ).thenAnswer(
          (_) async => Response<dynamic>(
            requestOptions: requestOptions,
            statusCode: 200,
            data: updatedDto.toJson(includeId: true),
          ),
        );

        final result = await client.updateRoutine(updatedDto);

        expect(result, updatedDto);
        verify(
          () => mockDio.put<dynamic>('/routines/1', data: updatedDto.toJson()),
        ).called(1);
      },
    );

    test(
      'deleteRoutine sends DELETE and maps 404 and connectionError',
      () async {
        when(() => mockDio.delete<dynamic>('/routines/1')).thenAnswer(
          (_) async => Response<dynamic>(
            requestOptions: requestOptions,
            statusCode: 200,
          ),
        );
        await client.deleteRoutine('1');
        verify(() => mockDio.delete<dynamic>('/routines/1')).called(1);

        when(() => mockDio.delete<dynamic>('/routines/1')).thenThrow(
          DioException.badResponse(
            statusCode: 404,
            requestOptions: requestOptions,
            response: Response<void>(
              requestOptions: requestOptions,
              statusCode: 404,
            ),
          ),
        );
        await expectLater(
          client.deleteRoutine('1'),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 404)),
        );

        when(() => mockDio.delete<dynamic>('/routines/1')).thenThrow(
          DioException(
            requestOptions: requestOptions,
            type: DioExceptionType.connectionError,
          ),
        );
        await expectLater(
          client.deleteRoutine('1'),
          throwsA(
            isA<ApiException>().having((e) => e.isNetworkError, 'net', true),
          ),
        );
      },
    );
  });
}
