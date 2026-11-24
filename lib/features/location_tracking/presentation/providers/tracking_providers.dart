import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/location_point.dart';
import '../../domain/usecases/sync_pending_locations_usecase.dart';
import 'di_providers.dart';

// --- Tracking State & Notifier ---

class TrackingState {
  final bool isTracking;
  final bool useSimulator;
  final LocationPoint? latestPoint;
  final List<LocationPoint> history;
  final String? error;

  const TrackingState({
    this.isTracking = false,
    this.useSimulator = true,
    this.latestPoint,
    this.history = const [],
    this.error,
  });

  TrackingState copyWith({
    bool? isTracking,
    bool? useSimulator,
    LocationPoint? latestPoint,
    List<LocationPoint>? history,
    String? error,
  }) {
    return TrackingState(
      isTracking: isTracking ?? this.isTracking,
      useSimulator: useSimulator ?? this.useSimulator,
      latestPoint: latestPoint ?? this.latestPoint,
      history: history ?? this.history,
      error: error,
    );
  }
}

class TrackingNotifier extends StateNotifier<TrackingState> {
  final Ref _ref;
  StreamSubscription<LocationPoint>? _subscription;

  TrackingNotifier(this._ref) : super(const TrackingState()) {
    _loadInitialHistory();
  }

  Future<void> _loadInitialHistory() async {
    final repo = _ref.read(locationRepositoryProvider);
    final history = await repo.getAllLocations();
    state = state.copyWith(
      history: history,
      latestPoint: history.isNotEmpty ? history.first : null,
    );
  }

  void toggleSimulatorMode(bool useSimulator) {
    if (state.isTracking) {
      stopTracking();
      state = state.copyWith(useSimulator: useSimulator);
      startTracking();
    } else {
      state = state.copyWith(useSimulator: useSimulator);
    }
  }

  void startTracking() {
    if (state.isTracking) return;

    final startUseCase = _ref.read(startTrackingUseCaseProvider);
    final processUseCase = _ref.read(processLocationUseCaseProvider);

    state = state.copyWith(isTracking: true, error: null);

    try {
      _subscription = startUseCase
          .execute(useSimulator: state.useSimulator)
          .listen(
        (point) async {
          // Process fix (offline-first save & optional immediate sync)
          final processed = await processUseCase.execute(point);

          // Refresh history from local database to reflect latest DB state
          final repo = _ref.read(locationRepositoryProvider);
          final updatedHistory = await repo.getAllLocations();

          state = state.copyWith(
            latestPoint: processed,
            history: updatedHistory,
          );

          // Update sync counts
          _ref.read(syncNotifierProvider.notifier).refreshCounts();
        },
        onError: (err) {
          state = state.copyWith(
            isTracking: false,
            error: err.toString(),
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        isTracking: false,
        error: e.toString(),
      );
    }
  }

  void stopTracking() {
    _subscription?.cancel();
    _subscription = null;
    _ref.read(stopTrackingUseCaseProvider).execute();
    state = state.copyWith(isTracking: false);
  }

  Future<void> refreshHistory() async {
    final repo = _ref.read(locationRepositoryProvider);
    final updatedHistory = await repo.getAllLocations();
    state = state.copyWith(history: updatedHistory);
  }

  Future<void> clearAll() async {
    stopTracking();
    final repo = _ref.read(locationRepositoryProvider);
    await repo.clearAllLocations();
    state = const TrackingState();
    _ref.read(syncNotifierProvider.notifier).refreshCounts();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final trackingNotifierProvider =
    StateNotifierProvider<TrackingNotifier, TrackingState>((ref) {
  return TrackingNotifier(ref);
});

// --- Connectivity Notifier ---

class ConnectivityState {
  final bool isOnline;
  final bool isSimulated;

  const ConnectivityState({
    required this.isOnline,
    this.isSimulated = false,
  });
}

class ConnectivityNotifier extends StateNotifier<ConnectivityState> {
  final Ref _ref;
  StreamSubscription<bool>? _subscription;

  ConnectivityNotifier(this._ref)
      : super(const ConnectivityState(isOnline: true)) {
    _init();
  }

  Future<void> _init() async {
    final repo = _ref.read(connectivityRepositoryProvider);
    final initialOnline = await repo.isOnline;
    state = ConnectivityState(isOnline: initialOnline);

    _subscription = repo.onConnectivityChanged.listen((online) {
      final wasOffline = !state.isOnline;
      state = ConnectivityState(
        isOnline: online,
        isSimulated: state.isSimulated,
      );

      // Auto-trigger sync when transitioning from offline -> online
      if (wasOffline && online) {
        _ref.read(syncNotifierProvider.notifier).triggerAutoSync();
      }
    });
  }

  void toggleSimulatedOnline(bool online) {
    final repo = _ref.read(connectivityRepositoryProvider);
    repo.setSimulatedOnlineStatus(online);
    state = ConnectivityState(isOnline: online, isSimulated: true);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final connectivityNotifierProvider =
    StateNotifierProvider<ConnectivityNotifier, ConnectivityState>((ref) {
  return ConnectivityNotifier(ref);
});

// --- Sync State & Notifier ---

class SyncState {
  final bool isSyncing;
  final int pendingCount;
  final int syncedCount;
  final int failedCount;
  final bool isSimulatingServerFailure;
  final SyncResult? lastResult;
  final String? syncError;

  const SyncState({
    this.isSyncing = false,
    this.pendingCount = 0,
    this.syncedCount = 0,
    this.failedCount = 0,
    this.isSimulatingServerFailure = false,
    this.lastResult,
    this.syncError,
  });

  SyncState copyWith({
    bool? isSyncing,
    int? pendingCount,
    int? syncedCount,
    int? failedCount,
    bool? isSimulatingServerFailure,
    SyncResult? lastResult,
    String? syncError,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      syncedCount: syncedCount ?? this.syncedCount,
      failedCount: failedCount ?? this.failedCount,
      isSimulatingServerFailure:
          isSimulatingServerFailure ?? this.isSimulatingServerFailure,
      lastResult: lastResult ?? this.lastResult,
      syncError: syncError,
    );
  }
}

class SyncNotifier extends StateNotifier<SyncState> {
  final Ref _ref;

  SyncNotifier(this._ref) : super(const SyncState()) {
    refreshCounts();
  }

  void setSimulatedServerFailure(bool fail) {
    final remoteDs = _ref.read(remoteLocationDataSourceProvider);
    remoteDs.setSimulatedFailure(fail);
    state = state.copyWith(isSimulatingServerFailure: fail);
  }

  Future<void> refreshCounts() async {
    final repo = _ref.read(locationRepositoryProvider);
    final all = await repo.getAllLocations();

    int pending = 0;
    int synced = 0;
    int failed = 0;

    for (final pt in all) {
      if (pt.syncStatus == SyncStatus.pending ||
          pt.syncStatus == SyncStatus.syncing) {
        pending++;
      } else if (pt.syncStatus == SyncStatus.synced) {
        synced++;
      } else if (pt.syncStatus == SyncStatus.failed) {
        failed++;
      }
    }

    state = state.copyWith(
      pendingCount: pending,
      syncedCount: synced,
      failedCount: failed,
    );
  }

  Future<void> triggerAutoSync() async {
    await triggerManualSync();
  }

  Future<void> triggerManualSync() async {
    if (state.isSyncing) return;

    state = state.copyWith(isSyncing: true, syncError: null);

    try {
      final syncUseCase = _ref.read(syncPendingLocationsUseCaseProvider);
      final result = await syncUseCase.execute();

      state = state.copyWith(
        isSyncing: false,
        lastResult: result,
      );

      // Refresh list and counts in tracking provider
      await refreshCounts();
      await _ref.read(trackingNotifierProvider.notifier).refreshHistory();
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        syncError: e.toString(),
      );
    }
  }
}

final syncNotifierProvider =
    StateNotifierProvider<SyncNotifier, SyncState>((ref) {
  return SyncNotifier(ref);
});
