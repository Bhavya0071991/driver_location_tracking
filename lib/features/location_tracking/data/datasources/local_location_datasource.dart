import 'package:sqflite/sqflite.dart';
import '../../../../core/database/database_helper.dart';
import '../../domain/entities/location_point.dart';
import '../models/location_point_model.dart';

abstract class LocalLocationDataSource {
  Future<void> saveLocation(LocationPointModel location);
  Future<List<LocationPointModel>> getPendingLocations();
  Future<List<LocationPointModel>> getAllLocations();
  Future<void> updateSyncStatus(String id, SyncStatus status, {int? retryCount, String? errorMessage});
  Future<int> resetStuckSyncingLocations();
  Future<bool> claimLocationForSync(String id);
  Future<void> clearAllLocations();
}

class LocalLocationDataSourceImpl implements LocalLocationDataSource {
  final DatabaseHelper databaseHelper;

  LocalLocationDataSourceImpl({required this.databaseHelper});

  @override
  Future<void> saveLocation(LocationPointModel location) async {
    final db = await databaseHelper.database;
    await db.insert(
      DatabaseHelper.tableName,
      location.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<LocationPointModel>> getPendingLocations() async {
    await resetStuckSyncingLocations();
    final db = await databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableName,
      where: 'sync_status = ? OR sync_status = ?',
      whereArgs: [SyncStatus.pending.name, SyncStatus.failed.name],
      orderBy: 'timestamp ASC',
    );
    return maps.map((map) => LocationPointModel.fromMap(map)).toList();
  }

  @override
  Future<int> resetStuckSyncingLocations() async {
    final db = await databaseHelper.database;
    return await db.update(
      DatabaseHelper.tableName,
      {'sync_status': SyncStatus.pending.name},
      where: 'sync_status = ?',
      whereArgs: [SyncStatus.syncing.name],
    );
  }

  @override
  Future<bool> claimLocationForSync(String id) async {
    final db = await databaseHelper.database;
    final count = await db.update(
      DatabaseHelper.tableName,
      {'sync_status': SyncStatus.syncing.name},
      where: 'id = ? AND (sync_status = ? OR sync_status = ?)',
      whereArgs: [id, SyncStatus.pending.name, SyncStatus.failed.name],
    );
    return count > 0;
  }

  @override
  Future<List<LocationPointModel>> getAllLocations() async {
    final db = await databaseHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableName,
      orderBy: 'timestamp DESC',
    );
    return maps.map((map) => LocationPointModel.fromMap(map)).toList();
  }

  @override
  Future<void> updateSyncStatus(
    String id,
    SyncStatus status, {
    int? retryCount,
    String? errorMessage,
  }) async {
    final db = await databaseHelper.database;
    final Map<String, dynamic> values = {
      'sync_status': status.name,
    };
    if (retryCount != null) {
      values['retry_count'] = retryCount;
    }
    if (errorMessage != null) {
      values['error_message'] = errorMessage;
    }

    await db.update(
      DatabaseHelper.tableName,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> clearAllLocations() async {
    final db = await databaseHelper.database;
    await db.delete(DatabaseHelper.tableName);
  }
}
