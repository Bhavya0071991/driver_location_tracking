enum SyncStatus { pending, syncing, synced, failed }

class LocationPoint {
  final String id;
  final double latitude;
  final double longitude;
  final double altitude;
  final double speed;
  final double accuracy;
  final DateTime timestamp;
  final SyncStatus syncStatus;
  final int retryCount;
  final String? errorMessage;

  const LocationPoint({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.altitude,
    required this.speed,
    required this.accuracy,
    required this.timestamp,
    this.syncStatus = SyncStatus.pending,
    this.retryCount = 0,
    this.errorMessage,
  });

  LocationPoint copyWith({
    String? id,
    double? latitude,
    double? longitude,
    double? altitude,
    double? speed,
    double? accuracy,
    DateTime? timestamp,
    SyncStatus? syncStatus,
    int? retryCount,
    String? errorMessage,
  }) {
    return LocationPoint(
      id: id ?? this.id,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      altitude: altitude ?? this.altitude,
      speed: speed ?? this.speed,
      accuracy: accuracy ?? this.accuracy,
      timestamp: timestamp ?? this.timestamp,
      syncStatus: syncStatus ?? this.syncStatus,
      retryCount: retryCount ?? this.retryCount,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationPoint &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
