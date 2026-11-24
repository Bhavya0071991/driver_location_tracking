import 'package:driver_location_tracking/features/location_tracking/domain/entities/location_point.dart';
import 'package:driver_location_tracking/features/location_tracking/domain/repositories/connectivity_repository.dart';
import 'package:driver_location_tracking/features/location_tracking/domain/repositories/location_repository.dart';
import 'package:driver_location_tracking/features/location_tracking/domain/usecases/process_location_usecase.dart';
import 'package:driver_location_tracking/features/location_tracking/domain/usecases/sync_pending_locations_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLocationRepository extends Mock implements LocationRepository {}
class MockConnectivityRepository extends Mock implements ConnectivityRepository {}

class FakeLocationPoint extends Fake implements LocationPoint {}

void main() {
  late MockLocationRepository mockLocationRepository;
  late MockConnectivityRepository mockConnectivityRepository;
  late ProcessLocationUseCase processLocationUseCase;
  late SyncPendingLocationsUseCase syncPendingLocationsUseCase;

  final testPoint = LocationPoint(
    id: 'test-loc-uuid-1',
    latitude: 37.7749,
    longitude: -122.4194,
    altitude: 10.0,
    speed: 15.0,
    accuracy: 3.0,
    timestamp: DateTime(2025, 1, 1, 12, 0, 0),
    syncStatus: SyncStatus.pending,
  );

  setUpAll(() {
    registerFallbackValue(FakeLocationPoint());
    registerFallbackValue(testPoint);
    registerFallbackValue(SyncStatus.pending);
  });

  setUp(() {
    mockLocationRepository = MockLocationRepository();
    mockConnectivityRepository = MockConnectivityRepository();

    processLocationUseCase = ProcessLocationUseCase(
      locationRepository: mockLocationRepository,
      connectivityRepository: mockConnectivityRepository,
    );

    syncPendingLocationsUseCase = SyncPendingLocationsUseCase(
      locationRepository: mockLocationRepository,
      connectivityRepository: mockConnectivityRepository,
    );
  });

  group('Offline Storage & Sync Tests', () {
    test('1. When offline, location is saved locally with PENDING status and remote sync is NOT triggered', () async {
      // Arrange
      when(() => mockConnectivityRepository.isOnline).thenAnswer((_) async => false);
      when(() => mockLocationRepository.saveLocalLocation(any())).thenAnswer((_) async {});

      // Act
      final result = await processLocationUseCase.execute(testPoint);

      // Assert
      expect(result.syncStatus, equals(SyncStatus.pending));
      verify(() => mockLocationRepository.saveLocalLocation(any())).called(1);
      verifyNever(() => mockLocationRepository.syncLocationToRemote(any()));
    });

    test('2. When online, pending locations in local storage are synced automatically to remote API', () async {
      // Arrange
      when(() => mockConnectivityRepository.isOnline).thenAnswer((_) async => true);
      when(() => mockLocationRepository.getPendingLocations())
          .thenAnswer((_) async => [testPoint]);
      when(() => mockLocationRepository.updateSyncStatus(
            any(),
            any(),
            retryCount: any(named: 'retryCount'),
            errorMessage: any(named: 'errorMessage'),
          )).thenAnswer((_) async {});
      when(() => mockLocationRepository.syncLocationToRemote(any()))
          .thenAnswer((_) async => true);

      // Act
      final syncResult = await syncPendingLocationsUseCase.execute();

      // Assert
      expect(syncResult.totalPending, equals(1));
      expect(syncResult.syncedCount, equals(1));
      expect(syncResult.failedCount, equals(0));

      verify(() => mockLocationRepository.updateSyncStatus('test-loc-uuid-1', SyncStatus.syncing)).called(1);
      verify(() => mockLocationRepository.syncLocationToRemote(testPoint)).called(1);
      verify(() => mockLocationRepository.updateSyncStatus('test-loc-uuid-1', SyncStatus.synced)).called(1);
    });

    test('3. When remote sync fails, status is marked FAILED and retry count is incremented', () async {
      // Arrange
      when(() => mockConnectivityRepository.isOnline).thenAnswer((_) async => true);
      when(() => mockLocationRepository.getPendingLocations())
          .thenAnswer((_) async => [testPoint]);
      when(() => mockLocationRepository.updateSyncStatus(
            any(),
            any(),
            retryCount: any(named: 'retryCount'),
            errorMessage: any(named: 'errorMessage'),
          )).thenAnswer((_) async {});
      when(() => mockLocationRepository.syncLocationToRemote(any()))
          .thenAnswer((_) async => false); // Server failure

      // Act
      final syncResult = await syncPendingLocationsUseCase.execute();

      // Assert
      expect(syncResult.syncedCount, equals(0));
      expect(syncResult.failedCount, equals(1));

      verify(() => mockLocationRepository.updateSyncStatus(
            'test-loc-uuid-1',
            SyncStatus.failed,
            retryCount: 1,
            errorMessage: 'Sync failed on retry 1',
          )).called(1);
    });
  });
}
