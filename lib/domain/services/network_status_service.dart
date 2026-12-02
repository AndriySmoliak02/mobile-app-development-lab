abstract interface class NetworkStatusService {
  Future<bool> hasInternetAccess();

  Stream<bool> get statusChanges;
}

class NetworkStatusException implements Exception {
  const NetworkStatusException(this.message);

  final String message;

  @override
  String toString() => message;
}
