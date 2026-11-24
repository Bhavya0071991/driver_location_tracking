import 'package:flutter/material.dart';
import '../../domain/entities/location_point.dart';

class StatusBadge extends StatelessWidget {
  final SyncStatus status;
  final int retryCount;

  const StatusBadge({
    super.key,
    required this.status,
    this.retryCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    String label;
    IconData icon;

    switch (status) {
      case SyncStatus.pending:
        backgroundColor = Colors.orange.shade100;
        textColor = Colors.orange.shade900;
        label = 'Pending';
        icon = Icons.cloud_upload_outlined;
        break;
      case SyncStatus.syncing:
        backgroundColor = Colors.blue.shade100;
        textColor = Colors.blue.shade900;
        label = 'Syncing';
        icon = Icons.sync;
        break;
      case SyncStatus.synced:
        backgroundColor = Colors.green.shade100;
        textColor = Colors.green.shade900;
        label = 'Synced';
        icon = Icons.check_circle_outline;
        break;
      case SyncStatus.failed:
        backgroundColor = Colors.red.shade100;
        textColor = Colors.red.shade900;
        label = retryCount > 0 ? 'Failed (x$retryCount)' : 'Failed';
        icon = Icons.error_outline;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
