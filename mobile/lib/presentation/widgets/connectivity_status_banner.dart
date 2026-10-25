import 'package:flutter/material.dart';
import 'package:peggy/core/services/background_connectivity_listener.dart';
import 'package:peggy/core/services/offline_sync_service.dart';

/// A sleek, animated connectivity status bar that notifies users
/// when Peggy is operating offline or automatically syncing in the background.
class ConnectivityStatusBanner extends StatefulWidget {
  final BackgroundConnectivityListener? connectivityListener;
  final OfflineSyncService? syncService;

  const ConnectivityStatusBanner({
    super.key,
    this.connectivityListener,
    this.syncService,
  });

  @override
  State<ConnectivityStatusBanner> createState() => _ConnectivityStatusBannerState();
}

class _ConnectivityStatusBannerState extends State<ConnectivityStatusBanner>
    with SingleTickerProviderStateMixin {
  late final BackgroundConnectivityListener _listener;
  late final OfflineSyncService _sync;
  bool _showReconnectedSuccess = false;

  @override
  void initState() {
    super.initState();
    _listener = widget.connectivityListener ?? BackgroundConnectivityListener();
    _sync = widget.syncService ?? OfflineSyncService();

    _listener.addOnSyncCompletedCallback(_handleSyncCompleted);
  }

  void _handleSyncCompleted(int count, int conflicts) {
    if (mounted && count > 0) {
      setState(() {
        _showReconnectedSuccess = true;
      });
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            _showReconnectedSuccess = false;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _listener.removeOnSyncCompletedCallback(_handleSyncCompleted);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _listener.isConnected,
      builder: (context, isOnline, _) {
        return ValueListenableBuilder<bool>(
          valueListenable: _listener.isAutoSyncing,
          builder: (context, isAutoSyncing, _) {
            final isOffline = !isOnline;
            final isSyncing = isAutoSyncing;
            final isSuccess = _showReconnectedSuccess;

            final isVisible = isOffline || isSyncing || isSuccess;

            return AnimatedCrossFade(
              duration: const Duration(milliseconds: 300),
              crossFadeState: isVisible
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              firstChild: _buildBanner(
                context,
                isOffline: isOffline,
                isSyncing: isSyncing,
                isSuccess: isSuccess,
              ),
              secondChild: const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }

  Widget _buildBanner(
    BuildContext context, {
    required bool isOffline,
    required bool isSyncing,
    required bool isSuccess,
  }) {
    Color backgroundColor;
    IconData icon;
    String message;

    if (isOffline) {
      backgroundColor = const Color(0xFF334155); // Slate slate-700
      icon = Icons.cloud_off_rounded;
      message = 'Offline Mode • Changes stored safely in local ledger';
    } else if (isSyncing) {
      backgroundColor = const Color(0xFF0369A1); // Deep oceanic blue
      icon = Icons.sync_rounded;
      message = 'Back Online • Syncing background ledger changes...';
    } else {
      backgroundColor = const Color(0xFF15803D); // Emerald green
      icon = Icons.cloud_done_rounded;
      message = 'Online • All background mutations synced';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            offset: const Offset(0, 1),
            blurRadius: 4,
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            if (isSyncing)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            else
              Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isOffline)
              ValueListenableBuilder<int>(
                valueListenable: _sync.pendingCount,
                builder: (context, pending, _) {
                  if (pending == 0) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$pending pending',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
