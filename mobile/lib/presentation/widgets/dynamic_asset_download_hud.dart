import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/data/models/dynamic_asset_package.dart';
import 'package:peggy/domain/services/dynamic_asset_downloader_service.dart';
import 'package:peggy/presentation/widgets/dynamic_asset_download_sheet.dart';

/// Floating / Docked On-Demand Download HUD for optional assets.
/// Displays byte progress, speed, and pause/resume controls non-intrusively
/// without blocking the user's main money-management and budgeting tasks.
class DynamicAssetDownloadHud extends StatelessWidget {
  final EdgeInsetsGeometry margin;

  const DynamicAssetDownloadHud({
    super.key,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final downloader = DynamicAssetDownloaderService();

    return ListenableBuilder(
      listenable: downloader,
      builder: (context, _) {
        if (!downloader.hasActiveOrPausedDownload || downloader.isHudDismissed) {
          return const SizedBox.shrink();
        }

        final snap = downloader.activeSnapshot;
        if (snap == null) return const SizedBox.shrink();

        final pkg = downloader.getPackage(snap.packageId);
        final isPaused = snap.status == AssetDownloadStatus.paused;
        final isVerifying = snap.status == AssetDownloadStatus.verifying;

        return Container(
          margin: margin,
          decoration: BoxDecoration(
            color: const Color(0xFF0D1722),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isPaused
                  ? Colors.amberAccent.withValues(alpha: 0.4)
                  : (isVerifying
                      ? Colors.tealAccent.withValues(alpha: 0.5)
                      : Colors.cyanAccent.withValues(alpha: 0.4)),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                DynamicAssetDownloadSheet.show(context, packageId: snap.packageId);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        // Status Icon
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: (isPaused
                                    ? Colors.amberAccent
                                    : (isVerifying ? Colors.tealAccent : Colors.cyanAccent))
                                .withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: isVerifying
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.tealAccent,
                                  ),
                                )
                              : Icon(
                                  isPaused ? Icons.pause_rounded : Icons.cloud_download_rounded,
                                  color: isPaused ? Colors.amberAccent : Colors.cyanAccent,
                                  size: 16,
                                ),
                        ),
                        const SizedBox(width: 10),

                        // Title & Telemetry
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      pkg?.name ?? snap.packageId,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isVerifying ? 'VERIFYING SHA-256' : '${snap.progressPercent}%',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isPaused
                                          ? Colors.amberAccent
                                          : (isVerifying ? Colors.tealAccent : Colors.cyanAccent),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isVerifying
                                    ? 'Verifying cryptographic checksum...'
                                    : '${snap.formattedDownloadedSize} / ${snap.formattedTotalSize} • ${snap.formattedSpeed} • ETA ${snap.formattedEta}',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.white60,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),

                        // Quick Controls
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                          icon: Icon(
                            isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                            color: isPaused ? Colors.tealAccent : Colors.amberAccent,
                            size: 20,
                          ),
                          tooltip: isPaused ? 'Resume' : 'Pause',
                          onPressed: isVerifying
                              ? null
                              : () {
                                  if (isPaused) {
                                    downloader.startDownload(snap.packageId);
                                  } else {
                                    downloader.pauseDownload(snap.packageId);
                                  }
                                },
                        ),
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                          icon: const Icon(Icons.close_rounded, color: Colors.white38, size: 16),
                          tooltip: 'Minimize HUD',
                          onPressed: () {
                            downloader.dismissHud();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Compact Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: snap.progressRatio,
                        minHeight: 3.5,
                        backgroundColor: Colors.white12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isPaused
                              ? Colors.amberAccent
                              : (isVerifying ? Colors.tealAccent : Colors.cyanAccent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
