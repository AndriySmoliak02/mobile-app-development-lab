import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';
import 'package:lab_04/domain/services/network_status_service.dart';

class ConnectivityNetworkStatusService implements NetworkStatusService {
  ConnectivityNetworkStatusService({
    Connectivity? connectivity,
    InternetConnection? internetConnection,
  }) : _connectivity = connectivity ?? Connectivity(),
       _internetConnection = internetConnection ?? InternetConnection();

  final Connectivity _connectivity;
  final InternetConnection _internetConnection;

  @override
  Future<bool> hasInternetAccess() async {
    try {
      final List<ConnectivityResult> connections = await _connectivity
          .checkConnectivity();
      if (connections.every(
        (ConnectivityResult result) => result == ConnectivityResult.none,
      )) {
        return false;
      }
      return await _internetConnection.hasInternetAccess;
    } on Exception catch (error) {
      throw NetworkStatusException(
        'Не вдалося перевірити інтернет-з’єднання: $error',
      );
    }
  }

  @override
  Stream<bool> get statusChanges {
    final StreamController<bool> controller = StreamController<bool>();
    StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;
    StreamSubscription<InternetStatus>? internetSubscription;

    controller.onListen = () {
      connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        (_) => unawaited(_emitCurrentStatus(controller)),
        onError: (Object error, StackTrace stackTrace) {
          if (!controller.isClosed) {
            controller.addError(
              NetworkStatusException('Не вдалося отримати стан мережі: $error'),
              stackTrace,
            );
          }
        },
      );
      internetSubscription = _internetConnection.onStatusChange.listen(
        (InternetStatus status) {
          if (!controller.isClosed) {
            controller.add(status == InternetStatus.connected);
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!controller.isClosed) {
            controller.addError(
              NetworkStatusException(
                'Не вдалося перевірити інтернет-з’єднання: $error',
              ),
              stackTrace,
            );
          }
        },
      );
      unawaited(_emitCurrentStatus(controller));
    };
    controller.onCancel = () async {
      await connectivitySubscription?.cancel();
      await internetSubscription?.cancel();
      await controller.close();
    };
    return controller.stream.distinct();
  }

  Future<void> _emitCurrentStatus(StreamController<bool> controller) async {
    try {
      final bool isAvailable = await hasInternetAccess();
      if (!controller.isClosed) {
        controller.add(isAvailable);
      }
    } on NetworkStatusException catch (error, stackTrace) {
      if (!controller.isClosed) {
        controller.addError(error, stackTrace);
      }
    }
  }
}
