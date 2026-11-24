import 'dart:async';
import '../models/location_point_model.dart';

abstract class RemoteLocationDataSource {
  Future<bool> sendLocationUpdate(LocationPointModel location);
  void setSimulatedFailure(bool shouldFail);
  List<String> get syncedRecordIds;
  void resetSyncedRecords();
}

class RemoteLocationDataSourceImpl implements RemoteLocationDataSource {
  final Set<String> _syncedRecordIds = {};
  bool _shouldSimulateFailure = false;

  @override
  void setSimulatedFailure(bool shouldFail) {
    _shouldSimulateFailure = shouldFail;
  }

  @override
  List<String> get syncedRecordIds => _syncedRecordIds.toList();

  @override
  void resetSyncedRecords() {
    _syncedRecordIds.clear();
  }

  @override
  Future<bool> sendLocationUpdate(LocationPointModel location) async {
    // Simulate network API latency
    await Future.delayed(const Duration(milliseconds: 300));

    if (_shouldSimulateFailure) {
      throw Exception('Mock REST API Error: 500 Internal Server Error');
    }

    // Deduplication check: Prevent duplicate submissions
    if (_syncedRecordIds.contains(location.id)) {
      // Record was already processed on server side (Idempotent response)
      return true;
    }

    // Process new record on server
    _syncedRecordIds.add(location.id);
    return true;
  }
}
