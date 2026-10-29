import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/data/models/dynamic_asset_package.dart';
import 'package:peggy/domain/services/dynamic_asset_downloader_service.dart';

/// High-aesthetic visual byte-progress sheet and cryptographic verification manager.
/// Allows downloading, pausing, resuming, and verifying optional module assets.
class DynamicAssetDownloadSheet extends StatelessWidget {
  final String packageId;

  const DynamicAssetDownloadSheet({
    super.key,
    required this.packageId,
  });

  /// Static helper to display the sheet modally from any screen.
  static Future<void> show(BuildContext context, {required String packageId}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DynamicAssetDownloadSheet(packageId: packageId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final downloader = DynamicAssetDownloaderService();
    final pkg = downloader.getPackage(packageId);

    if (pkg == null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xFF0F172A),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: const Text('Package not found', style: TextStyle(color: Colors.white)),
      );
    }

    return ListenableBuilder(
      listenable: downloader,
      builder: (context, _) {
        final snap = downloader.getSnapshot(packageId);
        final isDownloading = snap.status == AssetDownloadStatus.downloading;
        final isPaused = snap.status == AssetDownloadStatus.paused;
        final isVerifying = snap.status == AssetDownloadStatus.verifying;
        final isInstalled = snap.status == AssetDownloadStatus.installed;
        final isFailed = snap.status == AssetDownloadStatus.failed;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFF0A1118),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: Color(0xFF1E2D3D), width: 1.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle Pill
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF004D40).withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.4)),
                      ),
                      child: const Icon(
                        Icons.cloud_download_rounded,
                        color: Colors.tealAccent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.tealAccent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  pkg.category.toUpperCase(),
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.tealAccent,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'v${pkg.version}',
                                style: GoogleFonts.inter(fontSize: 11, color: Colors.white38),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pkg.name,
                            style: GoogleFonts.inter(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white60, size: 28),
                      tooltip: 'Minimize to HUD',
                      onPressed: () {
                        downloader.restoreHud();
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              const Divider(color: Color(0xFF162331), height: 1),

              // Scrollable Body
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Visual Byte Progress Card
                      _buildProgressCard(context, pkg, snap),

                      const SizedBox(height: 18),

                      // Cryptographic SHA-256 Integrity Verification Card
                      _buildSha256VerificationCard(context, pkg, snap),

                      const SizedBox(height: 18),

                      // Action Button Controls
                      _buildActionButtons(
                        context,
                        downloader,
                        pkg,
                        snap,
                        isDownloading: isDownloading,
                        isPaused: isPaused,
                        isVerifying: isVerifying,
                        isInstalled: isInstalled,
                        isFailed: isFailed,
                      ),

                      const SizedBox(height: 24),

                      // Package Description
                      Text(
                        'Package Overview',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pkg.description,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: Colors.white54,
                          height: 1.45,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Bundle Asset Manifest
                      Text(
                        'Included Asset Files (${pkg.assetFiles.length})',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...pkg.assetFiles.map((file) => _buildAssetFileRow(file, isInstalled)),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProgressCard(
    BuildContext context,
    DynamicAssetPackage pkg,
    AssetDownloadSnapshot snap,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF111E2B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1E3347)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Byte Transfer Progress',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white60,
                  letterSpacing: 0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.tealAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${snap.progressPercent}%',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.tealAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Linear Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: snap.progressRatio,
              minHeight: 10,
              backgroundColor: const Color(0xFF0B141D),
              valueColor: AlwaysStoppedAnimation<Color>(
                snap.status == AssetDownloadStatus.failed
                    ? Colors.redAccent
                    : (snap.status == AssetDownloadStatus.installed
                        ? Colors.tealAccent
                        : Colors.cyanAccent),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Byte stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transferred',
                    style: GoogleFonts.inter(fontSize: 11, color: Colors.white38),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${snap.formattedDownloadedSize} / ${pkg.formattedSize}',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'Speed',
                    style: GoogleFonts.inter(fontSize: 11, color: Colors.white38),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    snap.formattedSpeed,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.cyanAccent,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'ETA',
                    style: GoogleFonts.inter(fontSize: 11, color: Colors.white38),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    snap.formattedEta,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ],
          ),

          if (snap.currentStepDescription.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1722),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  if (snap.status == AssetDownloadStatus.downloading)
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent),
                    )
                  else if (snap.status == AssetDownloadStatus.installed)
                    const Icon(Icons.check_circle_rounded, color: Colors.tealAccent, size: 14)
                  else if (snap.status == AssetDownloadStatus.failed)
                    const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 14)
                  else
                    const Icon(Icons.pause_circle_outline_rounded, color: Colors.amberAccent, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      snap.currentStepDescription,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSha256VerificationCard(
    BuildContext context,
    DynamicAssetPackage pkg,
    AssetDownloadSnapshot snap,
  ) {
    Color cardBorder;
    Color badgeColor;
    IconData badgeIcon;
    String badgeTitle;
    String badgeSubtitle;

    if (snap.status == AssetDownloadStatus.installed && snap.isSha256Valid == true) {
      cardBorder = Colors.tealAccent.withValues(alpha: 0.4);
      badgeColor = Colors.tealAccent;
      badgeIcon = Icons.verified_rounded;
      badgeTitle = 'SHA-256 Bit-for-Bit Verified';
      badgeSubtitle = 'Cryptographic integrity confirmed against Peggy CDN registry.';
    } else if (snap.status == AssetDownloadStatus.verifying) {
      cardBorder = Colors.cyanAccent.withValues(alpha: 0.4);
      badgeColor = Colors.cyanAccent;
      badgeIcon = Icons.hourglass_top_rounded;
      badgeTitle = 'Computing SHA-256 Checksum...';
      badgeSubtitle = 'Verifying payload authenticity without blocking app UI.';
    } else if (snap.status == AssetDownloadStatus.failed) {
      cardBorder = Colors.redAccent.withValues(alpha: 0.4);
      badgeColor = Colors.redAccent;
      badgeIcon = Icons.gpp_bad_rounded;
      badgeTitle = 'Integrity Verification Failed';
      badgeSubtitle = snap.errorMessage ?? 'Checksum mismatch! Asset bundle discarded.';
    } else {
      cardBorder = const Color(0xFF1E3347);
      badgeColor = Colors.white54;
      badgeIcon = Icons.security_rounded;
      badgeTitle = 'SHA-256 Integrity Verification';
      badgeSubtitle = 'Automated cryptographic check runs upon 100% byte completion.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111E2B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(badgeIcon, color: badgeColor, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badgeTitle,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: badgeColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      badgeSubtitle,
                      style: GoogleFonts.inter(fontSize: 11.5, color: Colors.white54, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Expected Checksum pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF091017),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const Icon(Icons.fingerprint_rounded, color: Colors.white38, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Target SHA-256: ${pkg.expectedSha256}',
                    style: GoogleFonts.robotoMono(
                      fontSize: 10.5,
                      color: Colors.white70,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: pkg.expectedSha256));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('SHA-256 copied to clipboard'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  child: const Icon(Icons.copy_rounded, color: Colors.white38, size: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    DynamicAssetDownloaderService downloader,
    DynamicAssetPackage pkg,
    AssetDownloadSnapshot snap, {
    required bool isDownloading,
    required bool isPaused,
    required bool isVerifying,
    required bool isInstalled,
    required bool isFailed,
  }) {
    if (isInstalled) {
      return Column(
        children: [
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.check_rounded, color: Colors.black87),
            label: Text(
              'Package Installed & Verified',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.tealAccent,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFF162331),
                  title: Text('Offload Package?', style: GoogleFonts.inter(color: Colors.white)),
                  content: Text(
                    'Remove ${pkg.formattedSize} from local storage? Ledger transactions and financial progress remain permanently safe.',
                    style: GoogleFonts.inter(color: Colors.white70, fontSize: 13),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Offload'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await downloader.offloadPackage(pkg.id);
              }
            },
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 16),
            label: Text(
              'Offload Package to Free Storage',
              style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 12.5),
            ),
          ),
        ],
      );
    }

    if (isDownloading || isPaused || isVerifying) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isVerifying
                      ? null
                      : () {
                          if (isPaused) {
                            downloader.startDownload(pkg.id);
                          } else {
                            downloader.pauseDownload(pkg.id);
                          }
                        },
                  icon: Icon(
                    isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    color: Colors.black87,
                  ),
                  label: Text(
                    isPaused ? 'Resume Byte Stream' : 'Pause Download',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPaused ? Colors.tealAccent : Colors.amberAccent,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () async {
                  await downloader.cancelDownload(pkg.id);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.redAccent,
                  side: const BorderSide(color: Colors.redAccent),
                  minimumSize: const Size(80, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Cancel'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              downloader.restoreHud();
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.picture_in_picture_alt_rounded, size: 16, color: Colors.cyanAccent),
            label: Text(
              'Minimize to Floating HUD (Keep Budgeting)',
              style: GoogleFonts.inter(color: Colors.cyanAccent, fontSize: 13),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.3)),
              minimumSize: const Size.fromHeight(44),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      );
    }

    if (isFailed) {
      return Column(
        children: [
          ElevatedButton.icon(
            onPressed: () {
              downloader.startDownload(pkg.id);
            },
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            label: Text(
              'Retry Download & Verification',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      );
    }

    // Default Not Downloaded
    return ElevatedButton.icon(
      onPressed: () {
        downloader.startDownload(pkg.id);
      },
      icon: const Icon(Icons.download_rounded, color: Colors.black87),
      label: Text(
        'Start Background Download (${pkg.formattedSize})',
        style: GoogleFonts.inter(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: Colors.black87,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.tealAccent,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _buildAssetFileRow(String fileName, bool isInstalled) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1A24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, color: Colors.blueGrey, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              fileName,
              style: GoogleFonts.robotoMono(fontSize: 12, color: Colors.white70),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(
            isInstalled ? Icons.check_circle_rounded : Icons.pending_outlined,
            color: isInstalled ? Colors.tealAccent : Colors.white30,
            size: 16,
          ),
        ],
      ),
    );
  }
}
