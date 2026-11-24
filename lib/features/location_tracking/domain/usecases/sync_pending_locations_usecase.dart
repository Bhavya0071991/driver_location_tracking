import '../entities/location_point.dart';
import '../repositories/connectivity_repository.dart';
import '../repositories/location_repository.dart';

class SyncResult {
  final int totalPending;
  final int syncedCount;
  final int failedCount;

  const SyncResult({
    required this.totalPending,
    required this.syncedCount,
    required this.failedCount,
  });
}

class SyncPendingLocationsUseCase {
  final LocationRepository locationRepository;
  final ConnectivityRepository connectivityRepository;

  SyncPendingLocationsUseCase({
    required this.locationRepository,
    required this.connectivityRepository,
  });

  Future<SyncResult> execute() async {
    final isOnline = await connectivityRepository.isOnline;
    if (!isOnline) {
      return const SyncResult(totalPending: 0, syncedCount: 0, failedCount: 0);
    }

    final pendingPoints = await locationRepository.getPendingLocations();
    if (pendingPoints.isEmpty) {
      return const SyncResult(totalPending: 0, syncedCount: 0, failedCount: 0);
    }

    int syncedCount = 0;
    int failedCount = 0;

    for (final point in pendingPoints) {
      // Re-verify online status before each item in case connection drops mid-sync
      if (!await connectivityRepository.isOnline) break;

      await locationRepository.updateSyncStatus(point.id, SyncStatus.syncing);

      try {
        final success = await locationRepository.syncLocationToRemote(point);
        if (success) {
          await locationRepository.updateSyncStatus(point.id, SyncStatus.synced);
          syncedCount++;
        } else {
          final nextRetry = point.retryCount + 1;
          await locationRepository.updateSyncStatus(
            point.id,
            SyncStatus.failed,
            retryCount: nextRetry,
            errorMessage: 'Sync failed on retry $nextRetry',
          );
          failedCount++;
        }
      } catch (e) {
        final nextRetry = point.retryCount + 1;
        await locationRepository.updateSyncStatus(
          point.id,
          SyncStatus.failed,
          retryCount: nextRetry,
          errorMessage: e.toString(),
        );
        failedCount++;
      }
    }

    return SyncResult(
      totalPending: pendingPoints.length,
      syncedCount: syncedCount,
      failedCount: failedCount,
    );
  }
}
