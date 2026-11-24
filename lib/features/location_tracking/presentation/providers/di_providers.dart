import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/database_helper.dart';
import '../../data/datasources/local_location_datasource.dart';
import '../../data/datasources/location_datasource.dart';
import '../../data/datasources/remote_location_datasource.dart';
import '../../data/repositories/connectivity_repository_impl.dart';
import '../../data/repositories/location_repository_impl.dart';
import '../../domain/repositories/connectivity_repository.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/usecases/process_location_usecase.dart';
import '../../domain/usecases/start_tracking_usecase.dart';
import '../../domain/usecases/stop_tracking_usecase.dart';
import '../../domain/usecases/sync_pending_locations_usecase.dart';

final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  final helper = DatabaseHelper();
  ref.onDispose(() => helper.close());
  return helper;
});

final localLocationDataSourceProvider = Provider<LocalLocationDataSource>((ref) {
  return LocalLocationDataSourceImpl(
    databaseHelper: ref.watch(databaseHelperProvider),
  );
});

final remoteLocationDataSourceProvider = Provider<RemoteLocationDataSource>((ref) {
  return RemoteLocationDataSourceImpl();
});

final simulatedLocationDataSourceProvider = Provider<LocationDataSource>((ref) {
  return SimulatedLocationDataSource();
});

final gpsLocationDataSourceProvider = Provider<LocationDataSource>((ref) {
  return GpsLocationDataSource();
});

final connectivityRepositoryProvider = Provider<ConnectivityRepository>((ref) {
  return ConnectivityRepositoryImpl();
});

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepositoryImpl(
    localDataSource: ref.watch(localLocationDataSourceProvider),
    remoteDataSource: ref.watch(remoteLocationDataSourceProvider),
    simulatedLocationDataSource: ref.watch(simulatedLocationDataSourceProvider),
    gpsLocationDataSource: ref.watch(gpsLocationDataSourceProvider),
  );
});

final startTrackingUseCaseProvider = Provider<StartTrackingUseCase>((ref) {
  return StartTrackingUseCase(ref.watch(locationRepositoryProvider));
});

final stopTrackingUseCaseProvider = Provider<StopTrackingUseCase>((ref) {
  return StopTrackingUseCase(ref.watch(locationRepositoryProvider));
});

final processLocationUseCaseProvider = Provider<ProcessLocationUseCase>((ref) {
  return ProcessLocationUseCase(
    locationRepository: ref.watch(locationRepositoryProvider),
    connectivityRepository: ref.watch(connectivityRepositoryProvider),
  );
});

final syncPendingLocationsUseCaseProvider = Provider<SyncPendingLocationsUseCase>((ref) {
  return SyncPendingLocationsUseCase(
    locationRepository: ref.watch(locationRepositoryProvider),
    connectivityRepository: ref.watch(connectivityRepositoryProvider),
  );
});
