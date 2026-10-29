import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/data/models/dynamic_asset_package.dart';
import 'package:peggy/domain/services/dynamic_asset_downloader_service.dart';
import 'package:peggy/presentation/widgets/dynamic_asset_download_hud.dart';
import 'package:peggy/presentation/widgets/dynamic_asset_download_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final service = DynamicAssetDownloaderService();
    service.resetForTesting();
    await service.initialize();
  });

  group('DynamicAssetPackage & AssetDownloadSnapshot Unit Tests', () {
    test('Calculates formatted size and truncated SHA-256 correctly', () {
      final pkg = DynamicAssetPackage(
        id: 'test_pkg',
        name: 'Test 3D Sprites',
        description: 'Test Description',
        moduleTag: 'aquascape',
        version: '1.0.0',
        totalSizeBytes: 15728640, // 15.0 MB
        expectedSha256: '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
        assetFiles: ['sprite1.png', 'mesh.glb'],
        category: '3D Models',
      );

      expect(pkg.formattedSize, '15.0 MB');
      expect(pkg.truncatedSha256, '9f86d081...b0f00a08');
      expect(pkg.generateCanonicalPayload().isNotEmpty, isTrue);

      final hash = DynamicAssetPackage.computeExpectedHashForId('test_pkg', '1.0.0');
      expect(hash.length, 64);
    });

    test('AssetDownloadSnapshot progress, speed, and ETA calculations', () {
      final snap = AssetDownloadSnapshot(
        packageId: 'test_pkg',
        status: AssetDownloadStatus.downloading,
        downloadedBytes: 7864320, // 7.5 MB
        totalBytes: 15728640, // 15.0 MB
        bytesPerSecond: 2097152, // 2.0 MB/s
        lastUpdated: DateTime.now(),
      );

      expect(snap.progressRatio, 0.5);
      expect(snap.progressPercent, 50);
      expect(snap.formattedDownloadedSize, '7.5 MB');
      expect(snap.formattedTotalSize, '15.0 MB');
      expect(snap.formattedSpeed, '2.0 MB/s');
      expect(snap.formattedEta, '4s'); // 7.5 MB remaining / 2.0 MB/s ~ 4 seconds
    });

    test('AssetDownloadSnapshot JSON serialization round-trip', () {
      final snap = AssetDownloadSnapshot(
        packageId: 'aquascape_creature_sprites_3d',
        status: AssetDownloadStatus.installed,
        downloadedBytes: 14560000,
        totalBytes: 14560000,
        bytesPerSecond: 0.0,
        currentStepDescription: 'Installed & Verified',
        computedSha256: 'abc123sha256',
        isSha256Valid: true,
        lastUpdated: DateTime(2026, 10, 29),
      );

      final json = snap.toJson();
      final restored = AssetDownloadSnapshot.fromJson(json);

      expect(restored.packageId, snap.packageId);
      expect(restored.status, AssetDownloadStatus.installed);
      expect(restored.downloadedBytes, 14560000);
      expect(restored.isSha256Valid, isTrue);
      expect(restored.computedSha256, 'abc123sha256');
    });
  });

  group('DynamicAssetDownloaderService Workflow Tests', () {
    test('Initializes with standard optional asset packages in catalog', () {
      final service = DynamicAssetDownloaderService();
      final packages = service.packages;

      expect(packages.length, greaterThanOrEqualTo(4));
      expect(packages.any((p) => p.id == 'aquascape_creature_sprites_3d'), isTrue);
      expect(packages.any((p) => p.id == 'aquascape_coral_abyss_textures'), isTrue);
      expect(packages.any((p) => p.id == 'aquascape_ambient_shaders'), isTrue);
      expect(packages.any((p) => p.id == 'aquascape_marine_soundscapes'), isTrue);
    });

    test('Starts download and accumulates downloaded bytes', () async {
      final service = DynamicAssetDownloaderService();
      const pkgId = 'aquascape_ambient_shaders';

      service.startDownload(
        pkgId,
        chunkDuration: const Duration(milliseconds: 10),
        bytesPerChunk: 500000,
      );

      expect(service.activePackageId, pkgId);
      expect(service.hasActiveOrPausedDownload, isTrue);

      await Future.delayed(const Duration(milliseconds: 50));

      final snap = service.getSnapshot(pkgId);
      expect(snap.status, isIn([AssetDownloadStatus.downloading, AssetDownloadStatus.installed]));
      expect(snap.downloadedBytes, greaterThan(0));

      await service.cancelDownload(pkgId);
    });

    test('Pause preserves exact byte offset and resume continues from it', () async {
      final service = DynamicAssetDownloaderService();
      const pkgId = 'aquascape_creature_sprites_3d';

      service.startDownload(
        pkgId,
        chunkDuration: const Duration(milliseconds: 10),
        bytesPerChunk: 1000000,
      );

      await Future.delayed(const Duration(milliseconds: 35));
      await service.pauseDownload(pkgId);

      final pausedSnap = service.getSnapshot(pkgId);
      expect(pausedSnap.status, AssetDownloadStatus.paused);
      final savedOffset = pausedSnap.downloadedBytes;
      expect(savedOffset, greaterThan(0));

      // Wait a bit while paused to assert no progress is added
      await Future.delayed(const Duration(milliseconds: 30));
      expect(service.getSnapshot(pkgId).downloadedBytes, savedOffset);

      // Resume download
      service.startDownload(
        pkgId,
        chunkDuration: const Duration(milliseconds: 10),
        bytesPerChunk: 1000000,
      );

      await Future.delayed(const Duration(milliseconds: 35));
      final resumedSnap = service.getSnapshot(pkgId);
      expect(resumedSnap.downloadedBytes, greaterThan(savedOffset));

      await service.cancelDownload(pkgId);
    });

    test('Cryptographic SHA-256 verification succeeds for authentic payload', () async {
      final service = DynamicAssetDownloaderService();
      const pkgId = 'aquascape_marine_soundscapes';
      final pkg = service.getPackage(pkgId)!;

      // Start rapid download that reaches 100% and triggers verification
      service.startDownload(
        pkgId,
        chunkDuration: const Duration(milliseconds: 5),
        bytesPerChunk: pkg.totalSizeBytes, // Complete in 1 chunk
      );

      await Future.delayed(const Duration(milliseconds: 40));

      final finalSnap = service.getSnapshot(pkgId);
      expect(finalSnap.status, AssetDownloadStatus.installed);
      expect(finalSnap.isSha256Valid, isTrue);
      expect(finalSnap.computedSha256, pkg.expectedSha256);
      expect(finalSnap.downloadedBytes, pkg.totalSizeBytes);
    });

    test('Cryptographic SHA-256 verification fails when corrupt chunk is detected', () async {
      final service = DynamicAssetDownloaderService();
      const pkgId = 'aquascape_coral_abyss_textures';
      final pkg = service.getPackage(pkgId)!;

      // Simulate corrupted download
      service.startDownload(
        pkgId,
        simulateCorruption: true,
        chunkDuration: const Duration(milliseconds: 5),
        bytesPerChunk: pkg.totalSizeBytes,
      );

      await Future.delayed(const Duration(milliseconds: 40));

      final finalSnap = service.getSnapshot(pkgId);
      expect(finalSnap.status, AssetDownloadStatus.failed);
      expect(finalSnap.isSha256Valid, isFalse);
      expect(finalSnap.errorMessage, contains('Checksum mismatch'));
    });

    test('Offload removes package and resets storage status', () async {
      final service = DynamicAssetDownloaderService();
      const pkgId = 'aquascape_marine_soundscapes';
      final pkg = service.getPackage(pkgId)!;

      // Complete installation
      service.startDownload(
        pkgId,
        chunkDuration: const Duration(milliseconds: 5),
        bytesPerChunk: pkg.totalSizeBytes,
      );
      await Future.delayed(const Duration(milliseconds: 40));
      expect(service.getSnapshot(pkgId).status, AssetDownloadStatus.installed);

      // Offload package
      await service.offloadPackage(pkgId);
      final offloadedSnap = service.getSnapshot(pkgId);
      expect(offloadedSnap.status, AssetDownloadStatus.notDownloaded);
      expect(offloadedSnap.downloadedBytes, 0);
    });

    test('HUD dismiss and restore controls', () {
      final service = DynamicAssetDownloaderService();
      expect(service.isHudDismissed, isFalse);

      service.dismissHud();
      expect(service.isHudDismissed, isTrue);

      service.restoreHud();
      expect(service.isHudDismissed, isFalse);
    });
  });

  group('Dynamic Asset Download UI Widget Tests', () {
    testWidgets('DynamicAssetDownloadHud renders progress and handles pause/resume',
        (tester) async {
      final service = DynamicAssetDownloaderService();
      const pkgId = 'aquascape_creature_sprites_3d';

      // Start download
      service.startDownload(
        pkgId,
        chunkDuration: const Duration(milliseconds: 100),
        bytesPerChunk: 1000000,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DynamicAssetDownloadHud(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // HUD should be visible
      expect(find.byType(DynamicAssetDownloadHud), findsOneWidget);
      expect(find.textContaining('Aquascape 3D Creature Sprites'), findsOneWidget);
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

      // Tap pause button on HUD
      await tester.tap(find.byIcon(Icons.pause_rounded));
      await tester.pumpAndSettle();

      expect(service.getSnapshot(pkgId).status, AssetDownloadStatus.paused);
      expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

      // Dismiss HUD
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(service.isHudDismissed, isTrue);
      expect(find.textContaining('Aquascape 3D Creature Sprites'), findsNothing);

      await service.cancelDownload(pkgId);
    });

    testWidgets('DynamicAssetDownloadSheet renders byte progress and SHA-256 card',
        (tester) async {
      const pkgId = 'aquascape_creature_sprites_3d';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DynamicAssetDownloadSheet(packageId: pkgId),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aquascape 3D Creature Sprites & Vector Rigging'), findsOneWidget);
      expect(find.text('Byte Transfer Progress'), findsOneWidget);
      expect(find.text('SHA-256 Integrity Verification'), findsOneWidget);
      expect(find.text('Package Overview'), findsOneWidget);
      expect(find.textContaining('Included Asset Files'), findsOneWidget);
      expect(find.textContaining('Start Background Download'), findsOneWidget);
    });
  });
}
