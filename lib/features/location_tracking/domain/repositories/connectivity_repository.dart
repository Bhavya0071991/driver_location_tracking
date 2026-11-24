abstract class ConnectivityRepository {
  Stream<bool> get onConnectivityChanged;
  Future<bool> get isOnline;
  void setSimulatedOnlineStatus(bool online);
}
