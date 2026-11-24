import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../domain/repositories/connectivity_repository.dart';

class ConnectivityRepositoryImpl implements ConnectivityRepository {
  final Connectivity _connectivity;
  final StreamController<bool> _connectivityController = StreamController<bool>.broadcast();

  bool? _simulatedOnlineStatus;

  ConnectivityRepositoryImpl({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity() {
    _connectivity.onConnectivityChanged.listen((results) {
      if (_simulatedOnlineStatus == null) {
        final online = results.any((r) => r != ConnectivityResult.none);
        _connectivityController.add(online);
      }
    });
  }

  @override
  Stream<bool> get onConnectivityChanged => _connectivityController.stream;

  @override
  Future<bool> get isOnline async {
    if (_simulatedOnlineStatus != null) {
      return _simulatedOnlineStatus!;
    }
    final results = await _connectivity.checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  @override
  void setSimulatedOnlineStatus(bool online) {
    _simulatedOnlineStatus = online;
    _connectivityController.add(online);
  }
}
