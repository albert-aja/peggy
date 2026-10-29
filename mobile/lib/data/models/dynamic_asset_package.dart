import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Lifecycle status for dynamic on-demand asset bundles.
enum AssetDownloadStatus {
  notDownloaded,
  downloading,
  paused,
  verifying,
  installed,
  failed,
}

/// Metadata definition for an optional dynamic asset package.
class DynamicAssetPackage {
  final String id;
  final String name;
  final String description;
  final String moduleTag; // e.g. 'aquascape', 'themes', 'audio'
  final String version;
  final int totalSizeBytes;
  final String expectedSha256;
  final List<String> assetFiles;
  final String category; // '3D Sprites & Rigging', 'Abyss Textures', etc.
  final bool isOptional;
  final String? previewThumbnail;

  const DynamicAssetPackage({
    required this.id,
    required this.name,
    required this.description,
    required this.moduleTag,
    required this.version,
    required this.totalSizeBytes,
    required this.expectedSha256,
    required this.assetFiles,
    required this.category,
    this.isOptional = true,
    this.previewThumbnail,
  });

  /// Formatted size in megabytes (e.g. "14.6 MB")
  String get formattedSize {
    final mb = totalSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Truncated SHA-256 for compact UI displays (e.g. "9f86d...08")
  String get truncatedSha256 {
    if (expectedSha256.length <= 16) return expectedSha256;
    return '${expectedSha256.substring(0, 8)}...${expectedSha256.substring(expectedSha256.length - 8)}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'moduleTag': moduleTag,
        'version': version,
        'totalSizeBytes': totalSizeBytes,
        'expectedSha256': expectedSha256,
        'assetFiles': assetFiles,
        'category': category,
        'isOptional': isOptional,
        'previewThumbnail': previewThumbnail,
      };

  factory DynamicAssetPackage.fromJson(Map<String, dynamic> json) {
    return DynamicAssetPackage(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      moduleTag: json['moduleTag'] as String,
      version: json['version'] as String,
      totalSizeBytes: json['totalSizeBytes'] as int,
      expectedSha256: json['expectedSha256'] as String,
      assetFiles: List<String>.from(json['assetFiles'] as List),
      category: json['category'] as String,
      isOptional: json['isOptional'] as bool? ?? true,
      previewThumbnail: json['previewThumbnail'] as String?,
    );
  }

  /// Generates the deterministic canonical test payload bytes corresponding to this package.
  List<int> generateCanonicalPayload() {
    final rawKey = 'peggy_asset_bundle_${id}_$version';
    return utf8.encode(rawKey);
  }

  /// Computes the expected SHA-256 string for the canonical payload.
  static String computeExpectedHashForId(String id, String version) {
    final bytes = utf8.encode('peggy_asset_bundle_${id}_$version');
    return sha256.convert(bytes).toString();
  }
}

/// Real-time byte progress, speed, and integrity verification snapshot.
class AssetDownloadSnapshot {
  final String packageId;
  final AssetDownloadStatus status;
  final int downloadedBytes;
  final int totalBytes;
  final double bytesPerSecond; // Current download rate
  final String currentStepDescription;
  final String? computedSha256;
  final bool? isSha256Valid;
  final DateTime lastUpdated;
  final String? errorMessage;

  const AssetDownloadSnapshot({
    required this.packageId,
    required this.status,
    required this.downloadedBytes,
    required this.totalBytes,
    this.bytesPerSecond = 0.0,
    this.currentStepDescription = '',
    this.computedSha256,
    this.isSha256Valid,
    required this.lastUpdated,
    this.errorMessage,
  });

  /// 0.0 to 1.0 clamped progress ratio
  double get progressRatio {
    if (totalBytes <= 0) return 0.0;
    return (downloadedBytes / totalBytes).clamp(0.0, 1.0);
  }

  /// Progress as integer percent (0 to 100)
  int get progressPercent => (progressRatio * 100).toInt();

  /// Formatted downloaded megabytes (e.g. "9.4 MB")
  String get formattedDownloadedSize {
    final mb = downloadedBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Formatted total megabytes (e.g. "14.6 MB")
  String get formattedTotalSize {
    final mb = totalBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Human-readable download speed (e.g. "2.4 MB/s" or "320 KB/s")
  String get formattedSpeed {
    if (bytesPerSecond <= 0) return '0 KB/s';
    if (bytesPerSecond >= 1024 * 1024) {
      final mb = bytesPerSecond / (1024 * 1024);
      return '${mb.toStringAsFixed(1)} MB/s';
    } else {
      final kb = bytesPerSecond / 1024;
      return '${kb.toStringAsFixed(0)} KB/s';
    }
  }

  /// Estimated time remaining formatted as a concise string (e.g. "4s", "1m 12s")
  String get formattedEta {
    if (status == AssetDownloadStatus.installed) return 'Ready';
    if (status == AssetDownloadStatus.verifying) return 'Verifying...';
    if (bytesPerSecond <= 0 || downloadedBytes >= totalBytes) return '--';

    final remainingBytes = totalBytes - downloadedBytes;
    final remainingSeconds = (remainingBytes / bytesPerSecond).ceil();

    if (remainingSeconds < 60) {
      return '${remainingSeconds}s';
    } else {
      final minutes = remainingSeconds ~/ 60;
      final seconds = remainingSeconds % 60;
      return '${minutes}m ${seconds}s';
    }
  }

  AssetDownloadSnapshot copyWith({
    String? packageId,
    AssetDownloadStatus? status,
    int? downloadedBytes,
    int? totalBytes,
    double? bytesPerSecond,
    String? currentStepDescription,
    String? computedSha256,
    bool? isSha256Valid,
    DateTime? lastUpdated,
    String? errorMessage,
  }) {
    return AssetDownloadSnapshot(
      packageId: packageId ?? this.packageId,
      status: status ?? this.status,
      downloadedBytes: downloadedBytes ?? this.downloadedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      bytesPerSecond: bytesPerSecond ?? this.bytesPerSecond,
      currentStepDescription: currentStepDescription ?? this.currentStepDescription,
      computedSha256: computedSha256 ?? this.computedSha256,
      isSha256Valid: isSha256Valid ?? this.isSha256Valid,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  Map<String, dynamic> toJson() => {
        'packageId': packageId,
        'status': status.name,
        'downloadedBytes': downloadedBytes,
        'totalBytes': totalBytes,
        'bytesPerSecond': bytesPerSecond,
        'currentStepDescription': currentStepDescription,
        'computedSha256': computedSha256,
        'isSha256Valid': isSha256Valid,
        'lastUpdated': lastUpdated.toIso8601String(),
        'errorMessage': errorMessage,
      };

  factory AssetDownloadSnapshot.fromJson(Map<String, dynamic> json) {
    return AssetDownloadSnapshot(
      packageId: json['packageId'] as String,
      status: AssetDownloadStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => AssetDownloadStatus.notDownloaded,
      ),
      downloadedBytes: json['downloadedBytes'] as int? ?? 0,
      totalBytes: json['totalBytes'] as int? ?? 0,
      bytesPerSecond: (json['bytesPerSecond'] as num?)?.toDouble() ?? 0.0,
      currentStepDescription: json['currentStepDescription'] as String? ?? '',
      computedSha256: json['computedSha256'] as String?,
      isSha256Valid: json['isSha256Valid'] as bool?,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'] as String)
          : DateTime.now(),
      errorMessage: json['errorMessage'] as String?,
    );
  }
}
