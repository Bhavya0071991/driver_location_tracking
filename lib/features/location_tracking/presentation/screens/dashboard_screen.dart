import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tracking_providers.dart';
import '../widgets/location_item_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trackingState = ref.watch(trackingNotifierProvider);
    final trackingNotifier = ref.read(trackingNotifierProvider.notifier);

    final connectivityState = ref.watch(connectivityNotifierProvider);
    final connectivityNotifier = ref.read(connectivityNotifierProvider.notifier);

    final syncState = ref.watch(syncNotifierProvider);
    final syncNotifier = ref.read(syncNotifierProvider.notifier);

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Driver Location Tracker',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear History',
            onPressed: () {
              _showClearConfirmDialog(context, trackingNotifier);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await trackingNotifier.refreshHistory();
          await syncNotifier.refreshCounts();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Tracking Control Card
              Card(
                margin: const EdgeInsets.all(12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                trackingState.isTracking
                                    ? Icons.sensors
                                    : Icons.sensors_off,
                                color: trackingState.isTracking
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                trackingState.isTracking
                                    ? 'Tracking Active'
                                    : 'Tracking Stopped',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              const Text('Simulate GPS', style: TextStyle(fontSize: 12)),
                              Switch(
                                value: trackingState.useSimulator,
                                onChanged: (val) {
                                  trackingNotifier.toggleSimulatorMode(val);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: trackingState.isTracking
                                ? Colors.red.shade700
                                : theme.colorScheme.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            if (trackingState.isTracking) {
                              trackingNotifier.stopTracking();
                            } else {
                              trackingNotifier.startTracking();
                            }
                          },
                          icon: Icon(
                            trackingState.isTracking
                                ? Icons.stop
                                : Icons.play_arrow,
                          ),
                          label: Text(
                            trackingState.isTracking
                                ? 'STOP LOCATION TRACKING'
                                : 'START LOCATION TRACKING',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      if (trackingState.error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Error: ${trackingState.error}',
                          style: const TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // 2. Network & Server Simulation Controls
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Network & API Controls',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                connectivityState.isOnline
                                    ? Icons.wifi
                                    : Icons.wifi_off,
                                color: connectivityState.isOnline
                                    ? Colors.green
                                    : Colors.red,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                connectivityState.isOnline ? 'Online' : 'Offline Mode',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: connectivityState.isOnline
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                            ],
                          ),
                          TextButton.icon(
                            onPressed: () {
                              connectivityNotifier.toggleSimulatedOnline(
                                !connectivityState.isOnline,
                              );
                            },
                            icon: const Icon(Icons.swap_horiz, size: 18),
                            label: Text(
                              connectivityState.isOnline
                                  ? 'Simulate Offline'
                                  : 'Go Online',
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Simulate API Server Failure (500)',
                            style: TextStyle(fontSize: 12),
                          ),
                          Switch(
                            value: syncState.isSimulatingServerFailure,
                            onChanged: (val) {
                              syncNotifier.setSimulatedServerFailure(val);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Live Location Stats & Sync Summary Bar
              Card(
                margin: const EdgeInsets.all(12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem(
                            'Pending',
                            '${syncState.pendingCount}',
                            Colors.orange.shade800,
                          ),
                          _buildStatItem(
                            'Synced',
                            '${syncState.syncedCount}',
                            Colors.green.shade800,
                          ),
                          _buildStatItem(
                            'Failed',
                            '${syncState.failedCount}',
                            Colors.red.shade800,
                          ),
                          _buildStatItem(
                            'Total',
                            '${trackingState.history.length}',
                            Colors.blue.shade800,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: syncState.isSyncing || !connectivityState.isOnline
                              ? null
                              : () {
                                  syncNotifier.triggerManualSync();
                                },
                          icon: syncState.isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.sync),
                          label: Text(
                            syncState.isSyncing
                              ? 'Synchronizing...'
                              : 'SYNC PENDING RECORDS NOW',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 4. Location History Header & Queue List
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Location Updates Queue (${trackingState.history.length})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (trackingState.latestPoint != null)
                      Text(
                        'Latest: ${trackingState.latestPoint!.latitude.toStringAsFixed(4)}, ${trackingState.latestPoint!.longitude.toStringAsFixed(4)}',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                  ],
                ),
              ),

              if (trackingState.history.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No location points recorded yet.\nPress START LOCATION TRACKING to begin.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: trackingState.history.length,
                  itemBuilder: (context, index) {
                    final point = trackingState.history[index];
                    return LocationItemTile(point: point);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  void _showClearConfirmDialog(
    BuildContext context,
    TrackingNotifier trackingNotifier,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Locations'),
        content: const Text(
          'Are you sure you want to delete all stored local locations and reset mock backend synced records?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              trackingNotifier.clearAll();
              Navigator.pop(ctx);
            },
            child: const Text('CLEAR ALL', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
