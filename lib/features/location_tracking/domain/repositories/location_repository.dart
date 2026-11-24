import '../entities/location_point.dart';

abstract class LocationRepository {
  Stream<LocationPoint> getLocationStream({bool useSimulator = true});
  Future<void> saveLocalLocation(LocationPoint point);
  Future<List<LocationPoint>> getPendingLocations();
  Future<List<LocationPoint>> getAllLocations();
  Future<void> updateSyncStatus(String id, SyncStatus status, {int? retryCount, String? errorMessage});
  Future<bool> syncLocationToRemote(LocationPoint point);
  Future<void> clearAllLocations();
}
