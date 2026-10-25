import 'package:flutter/material.dart';
import 'package:peggy/data/models/maintenance_mode_info.dart';
import 'package:peggy/domain/services/maintenance_mode_service.dart';

/// User-facing banner and modal widgets displaying scheduled gateway maintenance alerts.
class MaintenanceBanner extends StatelessWidget {
  final MaintenanceModeInfo info;
  final VoidCallback? onDismiss;
  final VoidCallback? onDetails;

  const MaintenanceBanner({
    super.key,
    required this.info,
    this.onDismiss,
    this.onDetails,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = info.remainingMinutes;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF991B1B).withValues(alpha: 0.95), // Deep amber-crimson
            const Color(0xFF7F1D1D).withValues(alpha: 0.95),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            offset: const Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.build_circle_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          info.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (remaining != null && remaining > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade400,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '~${remaining}m left',
                            style: const TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info.bannerMessage,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 11,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onDetails ?? () => showMaintenanceDialog(context, info),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              child: const Text(
                'Details',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen or modal dialog detailing current system maintenance.
Future<void> showMaintenanceDialog(BuildContext context, MaintenanceModeInfo info) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext ctx) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        actionsPadding: const EdgeInsets.all(16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.engineering_rounded, color: Colors.amber.shade800, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                info.title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Text(
                info.bannerMessage,
                style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.black87),
              ),
            ),
            const SizedBox(height: 16),
            if (info.estimatedEndTime != null) ...[
              Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    'Est. Completion: ${info.estimatedEndTime!.toLocal().hour.toString().padLeft(2, '0')}:${info.estimatedEndTime!.toLocal().minute.toString().padLeft(2, '0')} (${info.remainingMinutes ?? 0}m remaining)',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            const Row(
              children: [
                Icon(Icons.shield_outlined, size: 16, color: Colors.grey),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your funds, balances, and security remain safe.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Dismiss'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Check Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0E323B), // Peggy dark teal brand
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              final updated = await MaintenanceModeService().checkServerStatus();
              if (context.mounted) {
                if (updated == null || !updated.enabled) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Peggy services are back online!')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Maintenance is still underway. Please try again soon.')),
                  );
                }
              }
            },
          ),
        ],
      );
    },
  );
}

/// Reactive wrapper that monitors [MaintenanceModeService] and inserts the maintenance banner
/// at the top of any screen when active.
class MaintenanceGate extends StatelessWidget {
  final Widget child;

  const MaintenanceGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MaintenanceModeInfo?>(
      valueListenable: MaintenanceModeService().activeMaintenanceNotifier,
      builder: (context, info, _) {
        if (info == null || !info.enabled) {
          return child;
        }
        return Column(
          children: [
            MaintenanceBanner(info: info),
            Expanded(child: child),
          ],
        );
      },
    );
  }
}
