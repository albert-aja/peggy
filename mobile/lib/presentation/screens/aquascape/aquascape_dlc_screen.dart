import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:peggy/domain/aquascape/models/dlc_package_model.dart';
import 'package:peggy/domain/aquascape/services/aquascape_dlc_manager.dart';
import 'package:peggy/domain/services/dynamic_asset_downloader_service.dart';
import 'package:peggy/data/models/dynamic_asset_package.dart';
import 'package:peggy/presentation/widgets/dynamic_asset_download_sheet.dart';
import 'package:peggy/presentation/widgets/dynamic_asset_download_hud.dart';

class AquascapeDlcScreen extends StatelessWidget {
  final VoidCallback onLaunchAquascape;

  const AquascapeDlcScreen({
    super.key,
    required this.onLaunchAquascape,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AquascapeDlcManager(),
      builder: (context, _) {
        final dlc = AquascapeDlcManager();
        final info = dlc.packageInfo;

        return Scaffold(
          backgroundColor: const Color(0xFF0A1118),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              'DLC Expansion Manager',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white70,
              ),
            ),
            centerTitle: true,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DynamicAssetDownloadHud(margin: EdgeInsets.only(bottom: 16)),
                // Hero Banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF00695C),
                        Color(0xFF004D40),
                        Color(0xFF0D47A1),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00695C).withValues(alpha: 0.35),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.tealAccent.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.5)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.cloud_download, color: Colors.tealAccent, size: 14),
                                const SizedBox(width: 5),
                                Text(
                                  'OPTIONAL EXPANSION',
                                  style: GoogleFonts.inter(
                                    color: Colors.tealAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            info.formattedSize,
                            style: GoogleFonts.inter(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        info.title,
                        style: GoogleFonts.inter(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        info.subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: Colors.tealAccent.shade100,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        info.description,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.85),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Download Progress / Action Card
                _buildActionCard(context, dlc),

                const SizedBox(height: 24),

                // Included Content Highlights
                Text(
                  'What’s Included in This DLC',
                  style: GoogleFonts.inter(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                ...info.featureHighlights.map((feature) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_rounded, color: Colors.tealAccent, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              feature,
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                color: Colors.white70,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),

                const SizedBox(height: 20),

                // Dynamic Asset Packages & Verification
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'On-Demand Asset Bundles (SHA-256)',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      'Tap to inspect HUD',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.tealAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ListenableBuilder(
                  listenable: DynamicAssetDownloaderService(),
                  builder: (context, _) {
                    final downloader = DynamicAssetDownloaderService();
                    final packages = downloader.packages;

                    return Column(
                      children: packages.map((pkg) {
                        final snap = downloader.getSnapshot(pkg.id);
                        final isInstalled = snap.status == AssetDownloadStatus.installed || dlc.isInstalled;
                        final isDownloading = snap.status == AssetDownloadStatus.downloading;
                        final isPaused = snap.status == AssetDownloadStatus.paused;
                        final isVerifying = snap.status == AssetDownloadStatus.verifying;

                        Color statusColor = Colors.white30;
                        IconData statusIcon = Icons.download_rounded;
                        String statusLabel = pkg.formattedSize;

                        if (isInstalled) {
                          statusColor = Colors.tealAccent;
                          statusIcon = Icons.verified_rounded;
                          statusLabel = 'Verified';
                        } else if (isVerifying) {
                          statusColor = Colors.cyanAccent;
                          statusIcon = Icons.hourglass_top_rounded;
                          statusLabel = 'Verifying';
                        } else if (isDownloading) {
                          statusColor = Colors.cyanAccent;
                          statusIcon = Icons.cloud_download_rounded;
                          statusLabel = '${snap.progressPercent}%';
                        } else if (isPaused) {
                          statusColor = Colors.amberAccent;
                          statusIcon = Icons.pause_rounded;
                          statusLabel = 'Paused';
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131F2B),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDownloading || isVerifying
                                  ? Colors.cyanAccent.withValues(alpha: 0.4)
                                  : (isInstalled
                                      ? Colors.tealAccent.withValues(alpha: 0.3)
                                      : Colors.white10),
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                DynamicAssetDownloadSheet.show(context, packageId: pkg.id);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(statusIcon, color: statusColor, size: 18),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.white10,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  pkg.category.toUpperCase(),
                                                  style: GoogleFonts.inter(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white60,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                pkg.formattedSize,
                                                style: GoogleFonts.inter(
                                                  fontSize: 11,
                                                  color: Colors.white38,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            pkg.name,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'SHA-256: ${pkg.truncatedSha256}',
                                            style: GoogleFonts.robotoMono(
                                              fontSize: 10,
                                              color: Colors.white38,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        statusLabel,
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: statusColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.chevron_right, color: Colors.white30, size: 18),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Storage offload option
                if (dlc.isInstalled)
                  Center(
                    child: TextButton.icon(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: const Color(0xFF162331),
                            title: Text('Offload DLC?', style: GoogleFonts.inter(color: Colors.white)),
                            content: Text(
                              'This will remove downloaded asset files to free ~28.5 MB of storage. Your unlocked creatures and pearl balance remain permanently safe.',
                              style: GoogleFonts.inter(color: Colors.white70, fontSize: 13),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Offload'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await dlc.offloadDlc();
                        }
                      },
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                      label: Text(
                        'Offload DLC to Free Storage',
                        style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 13),
                      ),
                    ),
                  ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionCard(BuildContext context, AquascapeDlcManager dlc) {
    if (dlc.isInstalled) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF112423),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.4)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.tealAccent, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DLC Installed & Verified',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'Ready for exploration • Real-time ocean active',
                        style: GoogleFonts.inter(color: Colors.tealAccent, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onLaunchAquascape,
              icon: const Icon(Icons.waves, color: Colors.black87),
              label: Text(
                'Dive Into Aquascape',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Colors.black87,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.tealAccent,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      );
    }

    if (dlc.status == DlcDownloadStatus.downloading ||
        dlc.status == DlcDownloadStatus.verifying ||
        dlc.status == DlcDownloadStatus.paused) {
      final isPaused = dlc.status == DlcDownloadStatus.paused;

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF131F2B),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dlc.currentStepName,
                  style: GoogleFonts.inter(
                    color: Colors.cyanAccent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${(dlc.progress * 100).toInt()}%',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: dlc.progress,
                minHeight: 8,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.tealAccent),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${dlc.formattedDownloadedSize} / ${dlc.packageInfo.formattedSize}',
                  style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: isPaused ? dlc.startDownload : dlc.pauseDownload,
                      child: Text(
                        isPaused ? 'Resume' : 'Pause',
                        style: GoogleFonts.inter(color: Colors.tealAccent, fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: dlc.cancelDownload,
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Default Not Downloaded State
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF131F2B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.file_download_outlined, color: Colors.tealAccent, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ready to Download',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'Download size: ${dlc.packageInfo.formattedSize} • Wi-Fi or Cellular',
                      style: GoogleFonts.inter(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: dlc.startDownload,
            icon: const Icon(Icons.download, color: Colors.black87),
            label: Text(
              'Download & Install (${dlc.packageInfo.formattedSize})',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.tealAccent,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}
