abstract class IConnectivityService {
  Future<bool> hasConnection();
  Stream<bool> get onConnectivityChanged;
  void dispose();
}
