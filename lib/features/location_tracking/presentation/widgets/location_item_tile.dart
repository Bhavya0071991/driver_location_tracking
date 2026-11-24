import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/location_point.dart';
import 'status_badge.dart';

class LocationItemTile extends StatelessWidget {
  final LocationPoint point;

  const LocationItemTile({super.key, required this.point});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('HH:mm:ss.SSS');
    final formattedTime = dateFormat.format(point.timestamp.toLocal());
    final speedKmH = (point.speed * 3.6).toStringAsFixed(1);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.navigation,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formattedTime,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                StatusBadge(
                  status: point.syncStatus,
                  retryCount: point.retryCount,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Lat: ${point.latitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Lng: ${point.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'Speed: $speedKmH km/h',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
                const SizedBox(width: 12),
                Text(
                  'Accuracy: ±${point.accuracy.toStringAsFixed(1)}m',
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
            if (point.errorMessage != null && point.errorMessage!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Error: ${point.errorMessage}',
                style: const TextStyle(fontSize: 11, color: Colors.red),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
