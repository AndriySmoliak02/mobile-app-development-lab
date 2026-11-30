import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_app/data/services/connectivity_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockConnectivity extends Mock implements Connectivity {}

void main() {
  late MockConnectivity mockConnectivity;
  late StreamController<List<ConnectivityResult>> rawController;
  late ConnectivityService service;

  setUp(() {
    mockConnectivity = MockConnectivity();
    rawController = StreamController<List<ConnectivityResult>>.broadcast();
    when(() => mockConnectivity.onConnectivityChanged)
        .thenAnswer((_) => rawController.stream);
    service = ConnectivityService(connectivity: mockConnectivity);
  });

  tearDown(() async {
    service.dispose();
    await rawController.close();
  });

  group('ConnectivityService - hasConnection', () {
    test('returns true for wifi and mobile results', () async {
      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.wifi]);
      expect(await service.hasConnection(), isTrue);

      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.mobile]);
      expect(await service.hasConnection(), isTrue);
    });

    test('returns false for none or empty results', () async {
      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => [ConnectivityResult.none]);
      expect(await service.hasConnection(), isFalse);

      when(() => mockConnectivity.checkConnectivity())
          .thenAnswer((_) async => []);
      expect(await service.hasConnection(), isFalse);
    });
  });

  group('ConnectivityService - onConnectivityChanged', () {
    test('maps ConnectivityResult lists to online booleans', () async {
      final events = <bool>[];
      final sub = service.onConnectivityChanged.listen(events.add);

      rawController.add([ConnectivityResult.none]);
      rawController.add([ConnectivityResult.wifi]);
      await Future<void>.delayed(Duration.zero);

      expect(events, [false, true]);
      await sub.cancel();
    });

    test('dispose cancels upstream subscription and closes stream', () async {
      expect(rawController.hasListener, isTrue);

      final done = expectLater(service.onConnectivityChanged, emitsDone);
      service.dispose();

      expect(rawController.hasListener, isFalse);
      await done;
    });
  });
}
