import '../entities/location_point.dart';
import '../repositories/connectivity_repository.dart';
import '../repositories/location_repository.dart';

class ProcessLocationUseCase {
  final LocationRepository locationRepository;
  final ConnectivityRepository connectivityRepository;

  ProcessLocationUseCase({
    required this.locationRepository,
    required this.connectivityRepository,
  });

  Future<LocationPoint> execute(LocationPoint point) async {
    // 1. Save locally with initial pending status (Offline-first approach)
    final pendingPoint = point.copyWith(syncStatus: SyncStatus.pending);
    await locationRepository.saveLocalLocation(pendingPoint);

    // 2. Check current connectivity
    final online = await connectivityRepository.isOnline;

    if (online) {
      // 3. Mark as syncing
      await locationRepository.updateSyncStatus(point.id, SyncStatus.syncing);

      try {
        final success = await locationRepository.syncLocationToRemote(pendingPoint);
        if (success) {
          await locationRepository.updateSyncStatus(point.id, SyncStatus.synced);
          return pendingPoint.copyWith(syncStatus: SyncStatus.synced);
        } else {
          await locationRepository.updateSyncStatus(
            point.id,
            SyncStatus.failed,
            retryCount: point.retryCount + 1,
            errorMessage: 'Server rejected transmission',
          );
          return pendingPoint.copyWith(
            syncStatus: SyncStatus.failed,
            retryCount: point.retryCount + 1,
            errorMessage: 'Server rejected transmission',
          );
        }
      } catch (e) {
        await locationRepository.updateSyncStatus(
          point.id,
          SyncStatus.failed,
          retryCount: point.retryCount + 1,
          errorMessage: e.toString(),
        );
        return pendingPoint.copyWith(
          syncStatus: SyncStatus.failed,
          retryCount: point.retryCount + 1,
          errorMessage: e.toString(),
        );
      }
    }

    return pendingPoint;
  }
}
