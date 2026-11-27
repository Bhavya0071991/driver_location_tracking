import 'package:driver_location_tracking/core/database/database_helper.dart';
import 'package:driver_location_tracking/features/location_tracking/data/datasources/local_location_datasource.dart';
import 'package:driver_location_tracking/features/location_tracking/data/models/location_point_model.dart';
import 'package:driver_location_tracking/features/location_tracking/domain/entities/location_point.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DatabaseHelper databaseHelper;
  late LocalLocationDataSource localDataSource;

  final sampleLocation1 = LocationPointModel(
    id: 'interrupted-loc-101',
    latitude: 37.7749,
    longitude: -122.4194,
    altitude: 15.0,
    speed: 12.5,
    accuracy: 4.0,
    timestamp: DateTime(2025, 1, 15, 10, 30, 0),
    syncStatus: SyncStatus.pending,
  );

  final sampleLocation2 = LocationPointModel(
    id: 'offline-loc-102',
    latitude: 37.7750,
    longitude: -122.4195,
    altitude: 16.0,
    speed: 14.0,
    accuracy: 3.5,
    timestamp: DateTime(2025, 1, 15, 10, 31, 0),
    syncStatus: SyncStatus.pending,
  );

  setUp(() async {
    databaseHelper = DatabaseHelper();
    localDataSource = LocalLocationDataSourceImpl(databaseHelper: databaseHelper);
    await localDataSource.clearAllLocations();
  });

  tearDown(() async {
    await databaseHelper.close();
  });

  group('Reliability & Recovery Integration Tests', () {
    test('1. Interrupted Upload Recovery: Stranded "syncing" records are automatically reset to "pending" on query', () async {
      // 1. Save location initially as pending
      await localDataSource.saveLocation(sampleLocation1);

      // 2. Simulate app starting upload and setting status to SYNCING
      await localDataSource.updateSyncStatus(sampleLocation1.id, SyncStatus.syncing);

      // Verify that DB directly holds 'syncing' status
      final db = await databaseHelper.database;
      final rawQueryBefore = await db.query(
        DatabaseHelper.tableName,
        where: 'id = ?',
        whereArgs: [sampleLocation1.id],
      );
      expect(rawQueryBefore.first['sync_status'], equals('syncing'));

      // 3. Simulate App Restart / Recovery: getPendingLocations() triggers recovery
      final pendingLocations = await localDataSource.getPendingLocations();

      // Assert that the interrupted upload record was recovered back to pending and returned
      expect(pendingLocations.length, equals(1));
      expect(pendingLocations.first.id, equals(sampleLocation1.id));
      expect(pendingLocations.first.syncStatus, equals(SyncStatus.pending));
    });

    test('2. Offline Persistence Across Restart: SQLite retains unsynced records after DB close & reopen', () async {
      // 1. Save multiple records offline
      await localDataSource.saveLocation(sampleLocation1);
      await localDataSource.saveLocation(sampleLocation2);

      // 2. Simulate complete app termination by closing the database instance
      await databaseHelper.close();

      // 3. Re-initialize datasource with fresh database instance (simulating app restart)
      final newDatabaseHelper = DatabaseHelper();
      final newLocalDataSource = LocalLocationDataSourceImpl(databaseHelper: newDatabaseHelper);

      // 4. Retrieve pending locations after restart
      final recoveredLocations = await newLocalDataSource.getPendingLocations();

      // Assert that both records survived app termination intact
      expect(recoveredLocations.length, equals(2));
      expect(recoveredLocations.any((l) => l.id == sampleLocation1.id), isTrue);
      expect(recoveredLocations.any((l) => l.id == sampleLocation2.id), isTrue);
      expect(recoveredLocations.every((l) => l.syncStatus == SyncStatus.pending), isTrue);

      await newDatabaseHelper.close();
    });

    test('3. Atomic Sync Claiming: Prevents duplicate concurrent sync executions on the same record', () async {
      // 1. Save location as pending
      await localDataSource.saveLocation(sampleLocation1);

      // 2. Process A claims record for sync
      final claimA = await localDataSource.claimLocationForSync(sampleLocation1.id);

      // 3. Process B attempts to claim the exact same record simultaneously
      final claimB = await localDataSource.claimLocationForSync(sampleLocation1.id);

      // Assert that Process A succeeded, while Process B was prevented from duplicate syncing
      expect(claimA, isTrue);
      expect(claimB, isFalse);
    });
  });
}
