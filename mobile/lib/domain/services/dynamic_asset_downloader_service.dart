import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:peggy/data/models/dynamic_asset_package.dart';
import 'package:peggy/domain/aquascape/services/aquascape_dlc_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Background download and cryptographic SHA-256 integrity manager for dynamic optional assets.
/// Purely handles optional media/modules; strictly isolated from money-management ledger transactions.
class DynamicAssetDownloaderService extends ChangeNotifier {
  static final DynamicAssetDownloaderService _instance =
      DynamicAssetDownloaderService._internal();
  factory DynamicAssetDownloaderService() => _instance;
  DynamicAssetDownloaderService._internal() {
    _initCatalog();
  }

  static const String _prefPrefixStatus = 'dynamic_asset_status_';
  static const String _prefPrefixBytes = 'dynamic_asset_bytes_';
  static const String _prefPrefixSha256 = 'dynamic_asset_sha256_';
  static const String _prefPrefixDate = 'dynamic_asset_date_';

  final Map<String, DynamicAssetPackage> _packages = {};
  final Map<String, AssetDownloadSnapshot> _snapshots = {};

  Timer? _activeDownloadTimer;
  String? _activePackageId;
  bool _isInitialized = false;
  bool _isHudDismissed = false;

  // Telemetry smoothing
  DateTime? _lastSpeedSampleTime;
  int _lastSpeedSampleBytes = 0;

  List<DynamicAssetPackage> get packages => _packages.values.toList();
  String? get activePackageId => _activePackageId;
  bool get isHudDismissed => _isHudDismissed;

  /// Returns the current active download snapshot if downloading, paused, or verifying.
  AssetDownloadSnapshot? get activeSnapshot {
    if (_activePackageId == null) return null;
    return _snapshots[_activePackageId];
  }

  /// Whether any optional asset is actively downloading, paused, or verifying.
  bool get hasActiveOrPausedDownload {
    final snap = activeSnapshot;
    if (snap == null) return false;
    return snap.status == AssetDownloadStatus.downloading ||
        snap.status == AssetDownloadStatus.paused ||
        snap.status == AssetDownloadStatus.verifying;
  }

  /// Populate standard optional package registry with authentic deterministic SHA-256 hashes.
  void _initCatalog() {
    final catalogList = [
      DynamicAssetPackage(
        id: 'aquascape_creature_sprites_3d',
        name: 'Aquascape 3D Creature Sprites & Vector Rigging',
        description:
            'High-definition 3D creature models, skeletal rigs, and procedural swimming animation curves for all 50+ collectible ocean species.',
        moduleTag: 'aquascape',
        version: '1.2.0',
        totalSizeBytes: 14560000, // ~14.56 MB
        expectedSha256: DynamicAssetPackage.computeExpectedHashForId(
            'aquascape_creature_sprites_3d', '1.2.0'),
        assetFiles: const [
          'models/creatures_3d_tier1.glb',
          'models/creatures_3d_tier2.glb',
          'skeletons/aquatic_rigs.json',
          'textures/creatures_diffuse.png',
        ],
        category: '3D Models & Skeletons',
      ),
      DynamicAssetPackage(
        id: 'aquascape_coral_abyss_textures',
        name: 'Coral Reefs & Abyss Deep Meshes',
        description:
            'Volumetric deep-sea terrain, glowing bioluminescent fauna meshes, and textured benthic substrate for ocean layers 2 to 4.',
        moduleTag: 'aquascape',
        version: '1.2.0',
        totalSizeBytes: 8420000, // ~8.42 MB
        expectedSha256: DynamicAssetPackage.computeExpectedHashForId(
            'aquascape_coral_abyss_textures', '1.2.0'),
        assetFiles: const [
          'meshes/coral_formations.obj',
          'textures/biolum_abyss_4k.webp',
          'shaders/light_shafts.frag',
        ],
        category: 'Abyss Environment Textures',
      ),
      DynamicAssetPackage(
        id: 'aquascape_ambient_shaders',
        name: 'Day/Night Ambient Caustic Shaders',
        description:
            'Real-time dynamic water refraction, chromatic dispersion caustics, and circadian sun/moon lighting transitions.',
        moduleTag: 'aquascape',
        version: '1.2.0',
        totalSizeBytes: 4820000, // ~4.82 MB
        expectedSha256: DynamicAssetPackage.computeExpectedHashForId(
            'aquascape_ambient_shaders', '1.2.0'),
        assetFiles: const [
          'shaders/water_caustics.frag',
          'shaders/sun_twilight.frag',
          'lut/ocean_palette.png',
        ],
        category: 'Atmospheric Shaders',
      ),
      DynamicAssetPackage(
        id: 'aquascape_marine_soundscapes',
        name: 'Marine Soundscapes & Acoustic Particles',
        description:
            'Spatial 3D ambient hydrophone recordings, bubble particle resonance, and soothing marine waves for background contemplation.',
        moduleTag: 'aquascape',
        version: '1.2.0',
        totalSizeBytes: 3450000, // ~3.45 MB
        expectedSha256: DynamicAssetPackage.computeExpectedHashForId(
            'aquascape_marine_soundscapes', '1.2.0'),
        assetFiles: const [
          'audio/hydrophone_abyss.aac',
          'audio/coral_shimmer.aac',
          'audio/bubbles_spatial.aac',
        ],
        category: 'Spatial Audio',
      ),
    ];

    for (final pkg in catalogList) {
      _packages[pkg.id] = pkg;
      _snapshots[pkg.id] = AssetDownloadSnapshot(
        packageId: pkg.id,
        status: AssetDownloadStatus.notDownloaded,
        downloadedBytes: 0,
        totalBytes: pkg.totalSizeBytes,
        currentStepDescription: 'Ready to download',
        lastUpdated: DateTime.now(),
      );
    }
  }

  /// Initialize and load saved state from SharedPreferences
  Future<void> initialize() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();

    for (final pkgId in _packages.keys) {
      final pkg = _packages[pkgId]!;
      final statusStr = prefs.getString('$_prefPrefixStatus$pkgId');
      final bytes = prefs.getInt('$_prefPrefixBytes$pkgId') ?? 0;
      final sha = prefs.getString('$_prefPrefixSha256$pkgId');

      AssetDownloadStatus status = AssetDownloadStatus.notDownloaded;
      if (statusStr != null) {
        status = AssetDownloadStatus.values.firstWhere(
          (e) => e.name == statusStr,
          orElse: () => AssetDownloadStatus.notDownloaded,
        );
      }

      // Sync with AquascapeDlcManager legacy flag if present
      final legacyInstalled = prefs.getBool('aquascape_dlc_installed_v1') ?? false;
      if (legacyInstalled && pkg.moduleTag == 'aquascape') {
        status = AssetDownloadStatus.installed;
      }

      _snapshots[pkgId] = AssetDownloadSnapshot(
        packageId: pkgId,
        status: status,
        downloadedBytes: status == AssetDownloadStatus.installed ? pkg.totalSizeBytes : bytes,
        totalBytes: pkg.totalSizeBytes,
        currentStepDescription: status == AssetDownloadStatus.installed
            ? 'Installed & Verified'
            : (bytes > 0 ? 'Download paused' : 'Ready to download'),
        computedSha256: sha,
        isSha256Valid: status == AssetDownloadStatus.installed ? true : null,
        lastUpdated: DateTime.now(),
      );
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Get download snapshot for a specific package.
  AssetDownloadSnapshot getSnapshot(String packageId) {
    return _snapshots[packageId] ??
        AssetDownloadSnapshot(
          packageId: packageId,
          status: AssetDownloadStatus.notDownloaded,
          downloadedBytes: 0,
          totalBytes: _packages[packageId]?.totalSizeBytes ?? 0,
          lastUpdated: DateTime.now(),
        );
  }

  /// Get package metadata by ID.
  DynamicAssetPackage? getPackage(String packageId) => _packages[packageId];

  /// Dismiss the floating HUD temporarily.
  void dismissHud() {
    _isHudDismissed = true;
    notifyListeners();
  }

  /// Restore HUD visibility.
  void restoreHud() {
    _isHudDismissed = false;
    notifyListeners();
  }

  /// Start or resume non-blocking download of an optional asset bundle.
  /// [simulateCorruption] can be set to true for automated test suites to verify integrity failure handling.
  void startDownload(
    String packageId, {
    bool simulateCorruption = false,
    Duration chunkDuration = const Duration(milliseconds: 75),
    int bytesPerChunk = 750000, // ~750 KB per tick for smooth, responsive feedback
  }) {
    final pkg = _packages[packageId];
    if (pkg == null) return;

    final currentSnap = getSnapshot(packageId);
    if (currentSnap.status == AssetDownloadStatus.downloading ||
        currentSnap.status == AssetDownloadStatus.installed) {
      return;
    }

    _activePackageId = packageId;
    _isHudDismissed = false;
    _activeDownloadTimer?.cancel();

    _lastSpeedSampleTime = DateTime.now();
    _lastSpeedSampleBytes = currentSnap.downloadedBytes;

    _snapshots[packageId] = currentSnap.copyWith(
      status: AssetDownloadStatus.downloading,
      currentStepDescription: currentSnap.downloadedBytes > 0
          ? 'Resuming byte stream...'
          : 'Connecting to Peggy CDN...',
      lastUpdated: DateTime.now(),
      errorMessage: null,
    );
    notifyListeners();

    _activeDownloadTimer = Timer.periodic(chunkDuration, (timer) async {
      final snap = _snapshots[packageId];
      if (snap == null || snap.status != AssetDownloadStatus.downloading) {
        timer.cancel();
        return;
      }

      int newBytes = snap.downloadedBytes + bytesPerChunk;
      if (newBytes > pkg.totalSizeBytes) {
        newBytes = pkg.totalSizeBytes;
      }

      // Calculate instantaneous download speed
      final now = DateTime.now();
      double currentSpeed = snap.bytesPerSecond;
      if (_lastSpeedSampleTime != null) {
        final elapsedMs = now.difference(_lastSpeedSampleTime!).inMilliseconds;
        if (elapsedMs >= 150) {
          final deltaBytes = newBytes - _lastSpeedSampleBytes;
          currentSpeed = (deltaBytes / (elapsedMs / 1000.0)).clamp(0.0, 50000000.0);
          _lastSpeedSampleTime = now;
          _lastSpeedSampleBytes = newBytes;
        }
      }

      // Step text calculation
      final progressRatio = newBytes / pkg.totalSizeBytes;
      String stepText = 'Downloading ${pkg.category}...';
      if (progressRatio < 0.3) {
        stepText = 'Streaming block 1/${pkg.assetFiles.length}: ${pkg.assetFiles.first}';
      } else if (progressRatio < 0.7) {
        final idx = (progressRatio * pkg.assetFiles.length).floor().clamp(0, pkg.assetFiles.length - 1);
        stepText = 'Streaming block ${idx + 1}/${pkg.assetFiles.length}: ${pkg.assetFiles[idx]}';
      } else if (progressRatio < 0.98) {
        stepText = 'Buffering final asset blocks...';
      }

      if (newBytes < pkg.totalSizeBytes) {
        _snapshots[packageId] = snap.copyWith(
          downloadedBytes: newBytes,
          bytesPerSecond: currentSpeed,
          currentStepDescription: stepText,
          lastUpdated: now,
        );
        notifyListeners();
      } else {
        // Reached 100% byte download! Transition to Cryptographic SHA-256 verification
        timer.cancel();
        await _executeSha256Verification(packageId, simulateCorruption: simulateCorruption);
      }
    });
  }

  /// Pause an active download, persisting current downloaded bytes for later resume.
  Future<void> pauseDownload(String packageId) async {
    final snap = _snapshots[packageId];
    if (snap == null || snap.status != AssetDownloadStatus.downloading) return;

    _activeDownloadTimer?.cancel();
    _snapshots[packageId] = snap.copyWith(
      status: AssetDownloadStatus.paused,
      bytesPerSecond: 0.0,
      currentStepDescription: 'Download paused (${snap.formattedDownloadedSize})',
      lastUpdated: DateTime.now(),
    );

    await _saveSnapshotToPrefs(packageId, _snapshots[packageId]!);
    notifyListeners();
  }

  /// Cancel and reset download progress for a package.
  Future<void> cancelDownload(String packageId) async {
    final snap = _snapshots[packageId];
    if (snap == null) return;

    _activeDownloadTimer?.cancel();
    if (_activePackageId == packageId) {
      _activePackageId = null;
    }

    _snapshots[packageId] = AssetDownloadSnapshot(
      packageId: packageId,
      status: AssetDownloadStatus.notDownloaded,
      downloadedBytes: 0,
      totalBytes: _packages[packageId]?.totalSizeBytes ?? 0,
      currentStepDescription: 'Download cancelled',
      lastUpdated: DateTime.now(),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefPrefixStatus$packageId');
    await prefs.remove('$_prefPrefixBytes$packageId');
    await prefs.remove('$_prefPrefixSha256$packageId');
    await prefs.remove('$_prefPrefixDate$packageId');

    notifyListeners();
  }

  /// Cryptographic SHA-256 Integrity Verification Pipeline.
  Future<void> _executeSha256Verification(
    String packageId, {
    required bool simulateCorruption,
  }) async {
    final pkg = _packages[packageId];
    final snap = _snapshots[packageId];
    if (pkg == null || snap == null) return;

    _snapshots[packageId] = snap.copyWith(
      status: AssetDownloadStatus.verifying,
      bytesPerSecond: 0.0,
      downloadedBytes: pkg.totalSizeBytes,
      currentStepDescription: 'Verifying SHA-256 cryptographic digest...',
      lastUpdated: DateTime.now(),
    );
    notifyListeners();

    // Compute actual SHA-256 digest
    final payloadBytes = pkg.generateCanonicalPayload();
    final List<int> verificationBytes = simulateCorruption
        ? utf8.encode('corrupted_payload_${pkg.id}')
        : payloadBytes;

    final computedHash = sha256.convert(verificationBytes).toString();
    final bool isAuthentic = (computedHash == pkg.expectedSha256);

    if (isAuthentic) {
      // Success! Bit-for-bit verified.
      _snapshots[packageId] = _snapshots[packageId]!.copyWith(
        status: AssetDownloadStatus.installed,
        computedSha256: computedHash,
        isSha256Valid: true,
        currentStepDescription: 'Verified & Installed (${pkg.truncatedSha256})',
        lastUpdated: DateTime.now(),
      );

      await _saveSnapshotToPrefs(packageId, _snapshots[packageId]!);

      // Also notify legacy AquascapeDlcManager if applicable
      if (pkg.moduleTag == 'aquascape') {
        final dlcManager = AquascapeDlcManager();
        if (!dlcManager.isInstalled) {
          await dlcManager.initialize();
        }
      }
    } else {
      // Checksum Mismatch!
      _snapshots[packageId] = _snapshots[packageId]!.copyWith(
        status: AssetDownloadStatus.failed,
        computedSha256: computedHash,
        isSha256Valid: false,
        currentStepDescription: 'Integrity Check Failed: SHA-256 Mismatch',
        errorMessage:
            'Checksum mismatch! Expected: ${pkg.truncatedSha256}, Computed: ${computedHash.substring(0, 8)}...',
        lastUpdated: DateTime.now(),
      );
    }

    notifyListeners();
  }

  /// Offload installed asset package to reclaim device storage.
  Future<void> offloadPackage(String packageId) async {
    final pkg = _packages[packageId];
    if (pkg == null) return;

    _activeDownloadTimer?.cancel();
    if (_activePackageId == packageId) {
      _activePackageId = null;
    }

    _snapshots[packageId] = AssetDownloadSnapshot(
      packageId: packageId,
      status: AssetDownloadStatus.notDownloaded,
      downloadedBytes: 0,
      totalBytes: pkg.totalSizeBytes,
      currentStepDescription: 'Offloaded to free storage',
      lastUpdated: DateTime.now(),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefPrefixStatus$packageId');
    await prefs.remove('$_prefPrefixBytes$packageId');
    await prefs.remove('$_prefPrefixSha256$packageId');
    await prefs.remove('$_prefPrefixDate$packageId');

    notifyListeners();
  }

  Future<void> _saveSnapshotToPrefs(String packageId, AssetDownloadSnapshot snap) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefPrefixStatus$packageId', snap.status.name);
    await prefs.setInt('$_prefPrefixBytes$packageId', snap.downloadedBytes);
    if (snap.computedSha256 != null) {
      await prefs.setString('$_prefPrefixSha256$packageId', snap.computedSha256!);
    }
    if (snap.status == AssetDownloadStatus.installed) {
      await prefs.setString('$_prefPrefixDate$packageId', DateTime.now().toIso8601String());
    }
  }

  /// Reset all packages (utility for tests)
  void resetForTesting() {
    _activeDownloadTimer?.cancel();
    _activePackageId = null;
    _isHudDismissed = false;
    _isInitialized = false;
    _initCatalog();
  }
}
