import 'package:flutter_app/data/models/routine_dto.dart';
import 'package:flutter_app/data/network/routine_api_client.dart';
import 'package:flutter_app/data/repositories/hive_routine_repository.dart';
import 'package:flutter_app/data/repositories/remote_routine_repository.dart';
import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/mocks.dart';

class MockRoutineApiClient extends Mock implements RoutineApiClient {}

class MockHiveRoutineRepository extends Mock implements HiveRoutineRepository {}

class FakeRoutineDto extends Fake implements RoutineDto {}

void main() {
  late MockRoutineApiClient mockApiClient;
  late MockHiveRoutineRepository mockLocalCache;
  late MockConnectivityService mockConnectivityService;
  late RemoteRoutineRepository repository;

  const remoteDto = RoutineDto(
    id: '4',
    time: '07:00 AM',
    title: 'Morning Wakeup',
    subtitle: 'Coffee ON',
    icon: 'wb_sunny',
    isActive: true,
  );
  final remoteDomain = remoteDto.toDomain();

  setUpAll(() {
    registerFallbackValue(FakeRoutineDto());
    registerFallbackValue(FakeRoutine());
  });

  setUp(() {
    mockApiClient = MockRoutineApiClient();
    mockLocalCache = MockHiveRoutineRepository();
    mockConnectivityService = MockConnectivityService();
    repository = RemoteRoutineRepository(
      apiClient: mockApiClient,
      localCache: mockLocalCache,
      connectivityService: mockConnectivityService,
    );
  });

  group('RemoteRoutineRepository - getAllRoutines', () {
    test(
      'fetches from API when online, syncs cache, and returns data',
      () async {
        when(() => mockConnectivityService.hasConnection())
            .thenAnswer((_) async => true);
        when(() => mockApiClient.fetchRoutines())
            .thenAnswer((_) async => [remoteDto]);
        when(() => mockLocalCache.replaceAll(any())).thenAnswer((_) async {});

        final result = await repository.getAllRoutines();

        expect(result, hasLength(1));
        expect(result.first.id, '4');
        expect(result.first.title, 'Morning Wakeup');
        verify(() => mockApiClient.fetchRoutines()).called(1);
        verify(
          () => mockLocalCache.replaceAll(
            any(
              that: isA<List<Routine>>()
                  .having((list) => list.length, 'length', 1)
                  .having((list) => list.first.id, 'first id', '4'),
            ),
          ),
        ).called(1);
      },
    );

    test('returns cached routines when offline without calling API', () async {
      when(() => mockConnectivityService.hasConnection())
          .thenAnswer((_) async => false);
      when(() => mockLocalCache.getAllRoutines())
          .thenAnswer((_) async => [remoteDomain]);

      final result = await repository.getAllRoutines();

      expect(result, [remoteDomain]);
      verifyNever(() => mockApiClient.fetchRoutines());
    });

    test(
      'throws network ApiException when offline and cache is empty',
      () async {
        when(() => mockConnectivityService.hasConnection())
            .thenAnswer((_) async => false);
        when(() => mockLocalCache.getAllRoutines()).thenAnswer((_) async => []);

        await expectLater(
          repository.getAllRoutines(),
          throwsA(
            isA<ApiException>().having(
              (e) => e.isNetworkError,
              'isNetworkError',
              isTrue,
            ),
          ),
        );
        verifyNever(() => mockApiClient.fetchRoutines());
      },
    );

    test(
      'falls back to cache when API fails or rethrows if cache empty',
      () async {
        when(() => mockConnectivityService.hasConnection())
            .thenAnswer((_) async => true);
        when(
          () => mockApiClient.fetchRoutines(),
        ).thenThrow(const ApiException('Server error (500).', statusCode: 500));
        when(() => mockLocalCache.getAllRoutines())
            .thenAnswer((_) async => [remoteDomain]);

        final cached = await repository.getAllRoutines();
        expect(cached, [remoteDomain]);

        when(() => mockLocalCache.getAllRoutines()).thenAnswer((_) async => []);
        await expectLater(
          repository.getAllRoutines(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
          ),
        );
      },
    );
  });

  group('RemoteRoutineRepository - mutations', () {
    test(
      'resolves server-assigned id across add, update, and delete',
      () async {
        const localDraft = Routine(
          id: 'local_temp_123',
          time: '08:00 AM',
          title: 'Standup',
          subtitle: 'Desk Lamp ON',
          icon: 'device_hub',
        );
        const serverCreated = RoutineDto(
          id: '99',
          time: '08:00 AM',
          title: 'Standup',
          subtitle: 'Desk Lamp ON',
          icon: 'device_hub',
          isActive: true,
        );
        const serverUpdated = RoutineDto(
          id: '99',
          time: '08:00 AM',
          title: 'Standup',
          subtitle: 'Desk Lamp ON',
          icon: 'device_hub',
          isActive: false,
        );

        when(() => mockConnectivityService.hasConnection())
            .thenAnswer((_) async => true);
        when(() => mockApiClient.createRoutine(any()))
            .thenAnswer((_) async => serverCreated);
        when(() => mockApiClient.updateRoutine(any()))
            .thenAnswer((_) async => serverUpdated);
        when(() => mockApiClient.deleteRoutine(any())).thenAnswer((_) async {});
        when(() => mockLocalCache.addRoutine(any())).thenAnswer((_) async {});
        when(() => mockLocalCache.updateRoutine(any()))
            .thenAnswer((_) async {});
        when(() => mockLocalCache.deleteRoutine(any()))
            .thenAnswer((_) async {});

        await repository.addRoutine(localDraft);
        verify(
          () => mockLocalCache.addRoutine(
            any(that: isA<Routine>().having((r) => r.id, 'id', '99')),
          ),
        ).called(1);

        await repository.updateRoutine(localDraft.copyWith(isActive: false));
        verify(
          () => mockApiClient.updateRoutine(
            any(
              that: isA<RoutineDto>()
                  .having((d) => d.id, 'id', '99')
                  .having((d) => d.isActive, 'isActive', isFalse),
            ),
          ),
        ).called(1);
        verify(
          () => mockLocalCache.updateRoutine(
            any(that: isA<Routine>().having((r) => r.id, 'id', '99')),
          ),
        ).called(1);

        await repository.deleteRoutine('local_temp_123');
        verify(() => mockApiClient.deleteRoutine('99')).called(1);
        verify(() => mockLocalCache.deleteRoutine('99')).called(1);
      },
    );

    test('blocks add, update, and delete while offline', () async {
      when(() => mockConnectivityService.hasConnection())
          .thenAnswer((_) async => false);

      await expectLater(
        repository.addRoutine(testRoutine),
        throwsA(
          isA<ApiException>().having((e) => e.isNetworkError, 'net', isTrue),
        ),
      );
      await expectLater(
        repository.updateRoutine(testRoutine),
        throwsA(
          isA<ApiException>().having((e) => e.isNetworkError, 'net', isTrue),
        ),
      );
      await expectLater(
        repository.deleteRoutine('1'),
        throwsA(
          isA<ApiException>().having((e) => e.isNetworkError, 'net', isTrue),
        ),
      );

      verifyNever(() => mockApiClient.createRoutine(any()));
      verifyNever(() => mockApiClient.updateRoutine(any()));
      verifyNever(() => mockApiClient.deleteRoutine(any()));
    });
  });
}
