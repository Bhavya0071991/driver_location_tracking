import 'dart:async';
import '../../domain/entities/location_point.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/local_location_datasource.dart';
import '../datasources/location_datasource.dart';
import '../datasources/remote_location_datasource.dart';
import '../models/location_point_model.dart';

class LocationRepositoryImpl implements LocationRepository {
  final LocalLocationDataSource localDataSource;
  final RemoteLocationDataSource remoteDataSource;
  final LocationDataSource simulatedLocationDataSource;
  final LocationDataSource gpsLocationDataSource;

  LocationRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    required this.simulatedLocationDataSource,
    required this.gpsLocationDataSource,
  });

  @override
  Stream<LocationPoint> getLocationStream({bool useSimulator = true}) {
    final dataSource = useSimulator ? simulatedLocationDataSource : gpsLocationDataSource;
    return dataSource.getLocationStream();
  }

  @override
  Future<void> saveLocalLocation(LocationPoint point) async {
    final model = LocationPointModel.fromEntity(point);
    await localDataSource.saveLocation(model);
  }

  @override
  Future<List<LocationPoint>> getPendingLocations() async {
    return await localDataSource.getPendingLocations();
  }

  @override
  Future<List<LocationPoint>> getAllLocations() async {
    return await localDataSource.getAllLocations();
  }

  @override
  Future<void> updateSyncStatus(
    String id,
    SyncStatus status, {
    int? retryCount,
    String? errorMessage,
  }) async {
    await localDataSource.updateSyncStatus(
      id,
      status,
      retryCount: retryCount,
      errorMessage: errorMessage,
    );
  }

  @override
  Future<bool> syncLocationToRemote(LocationPoint point) async {
    final model = LocationPointModel.fromEntity(point);
    return await remoteDataSource.sendLocationUpdate(model);
  }

  @override
  Future<void> clearAllLocations() async {
    await localDataSource.clearAllLocations();
    remoteDataSource.resetSyncedRecords();
  }
}
