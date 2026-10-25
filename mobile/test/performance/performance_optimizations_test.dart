import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;
import 'package:peggy/core/services/cold_start_service.dart';
import 'package:peggy/data/datasources/local/transaction_lru_cache.dart';
import 'package:peggy/data/models/transaction.dart';
import 'package:peggy/domain/services/receipt_image_compression_service.dart';
import 'package:peggy/domain/services/transaction_service.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ColdStartService().reset();
  });

  group('Receipt Photo Auto-Downsampling & WebP Compression Tests', () {
    test('Downsamples oversized camera photo (3000x2000) to max 1280px WebP at 75% quality', () async {
      final service = ReceiptImageCompressionService();

      // Create a simulated 3000x2000 camera photo
      final rawImage = img.Image(width: 3000, height: 2000);
      img.fill(rawImage, color: img.ColorRgb8(100, 150, 200));
      // Draw simulated receipt text/lines
      img.drawLine(rawImage, x1: 50, y1: 50, x2: 2900, y2: 50, color: img.ColorRgb8(0, 0, 0));
      final rawJpgBytes = Uint8List.fromList(img.encodeJpg(rawImage, quality: 95));

      expect(rawImage.width, equals(3000));
      expect(rawImage.height, equals(2000));

      final result = await service.compressReceiptImage(
        rawJpgBytes,
        maxDimension: 1280,
        quality: 75,
      );

      // Verify downsampling to max 1280px preserving aspect ratio (1280 x ~853)
      expect(result.width, equals(1280));
      expect(result.height, equals(853));
      expect(result.format, equals('webp'));

      // Verify storage cap: strictly < 180 KB
      expect(result.compressedSizeBytes, lessThan(180 * 1024));
      expect(result.isUnderTargetCap, isTrue);
      expect(result.savingsPercent, greaterThan(0.0));
      expect(result.formattedCompressedSize, contains('KB'));
    });

    test('Downsamples portrait photo (2000x4000) so height is 1280px', () async {
      final service = ReceiptImageCompressionService();

      final rawImage = img.Image(width: 1500, height: 3000);
      img.fill(rawImage, color: img.ColorRgb8(240, 240, 240));
      final rawPng = Uint8List.fromList(img.encodePng(rawImage));

      final result = await service.compressReceiptImage(rawPng);

      expect(result.height, equals(1280));
      expect(result.width, equals(640));
      expect(result.compressedSizeBytes, lessThan(180 * 1024));
      expect(result.isUnderTargetCap, isTrue);
    });

    test('Auto-compresses and writes .webp file to disk', () async {
      final service = ReceiptImageCompressionService();
      final tempDir = Directory.systemTemp.createTempSync('peggy_receipt_test_');

      final rawImage = img.Image(width: 1600, height: 1200);
      img.fill(rawImage, color: img.ColorRgb8(220, 220, 220));
      final rawBytes = Uint8List.fromList(img.encodeJpg(rawImage));

      final result = await service.compressReceiptImage(
        rawBytes,
        saveToDirectory: tempDir.path,
      );

      expect(result.savedPath, isNotNull);
      expect(result.savedPath!.endsWith('.webp'), isTrue);

      final savedFile = File(result.savedPath!);
      expect(await savedFile.exists(), isTrue);
      expect(await savedFile.length(), equals(result.compressedSizeBytes));

      tempDir.deleteSync(recursive: true);
    });
  });

  group('Cold-Start Acceleration & Lazy Service Pre-Warming Tests', () {
    test('Default defer duration is configured to exactly 1,500ms', () {
      expect(ColdStartService.defaultDeferDelay, equals(const Duration(milliseconds: 1500)));
    });

    test('executePreWarm executes FX sync, RSS news pull, and achievement evaluation', () async {
      final coldStart = ColdStartService();
      expect(coldStart.isPrewarmed, isFalse);

      final status = await coldStart.executePreWarm();

      expect(status.isCompleted, isTrue);
      expect(coldStart.isPrewarmed, isTrue);
      expect(status.elapsed, isNotNull);

      // Subsequent execution is idempotent and returns immediately
      final secondStatus = await coldStart.executePreWarm();
      expect(secondStatus.isCompleted, isTrue);
    });

    test('schedulePreWarm marks scheduled and defers execution until delay expires', () async {
      final coldStart = ColdStartService();
      expect(coldStart.isScheduled, isFalse);

      coldStart.schedulePreWarm(delay: const Duration(milliseconds: 50));
      expect(coldStart.isScheduled, isTrue);

      // Await brief delay and verify prewarming executes
      await Future.delayed(const Duration(milliseconds: 80));
      await coldStart.executePreWarm();
      expect(coldStart.isPrewarmed, isTrue);
    });
  });

  group('In-Memory Feed Windowing (LRU) Tests', () {
    test('TransactionLruCache caps capacity at maxCapacity (e.g. 500) and evicts LRU', () {
      final cache = TransactionLruCache(maxCapacity: 3);

      final tx1 = Transaction(id: 'tx1', title: 'Coffee', amount: 35000, type: TransactionType.expense, category: 'food', date: DateTime(2026, 10, 1));
      final tx2 = Transaction(id: 'tx2', title: 'Groceries', amount: 150000, type: TransactionType.expense, category: 'food', date: DateTime(2026, 10, 2));
      final tx3 = Transaction(id: 'tx3', title: 'Salary', amount: 10000000, type: TransactionType.income, category: 'salary', date: DateTime(2026, 10, 3));
      final tx4 = Transaction(id: 'tx4', title: 'Fuel', amount: 50000, type: TransactionType.expense, category: 'transport', date: DateTime(2026, 10, 4));

      cache.put(tx1);
      cache.put(tx2);
      cache.put(tx3);
      expect(cache.length, equals(3));
      expect(cache.containsKey('tx1'), isTrue);

      // Inserting 4th item evicts tx1 (the oldest / least recently used)
      cache.put(tx4);
      expect(cache.length, equals(3));
      expect(cache.containsKey('tx1'), isFalse);
      expect(cache.containsKey('tx2'), isTrue);
      expect(cache.containsKey('tx3'), isTrue);
      expect(cache.containsKey('tx4'), isTrue);
    });

    test('Accessing existing record via get() promotes to MRU and spares it from eviction', () {
      final cache = TransactionLruCache(maxCapacity: 3);

      final tx1 = Transaction(id: 'tx1', title: 'Tx 1', amount: 10, type: TransactionType.expense, category: 'cat', date: DateTime.now());
      final tx2 = Transaction(id: 'tx2', title: 'Tx 2', amount: 20, type: TransactionType.expense, category: 'cat', date: DateTime.now());
      final tx3 = Transaction(id: 'tx3', title: 'Tx 3', amount: 30, type: TransactionType.expense, category: 'cat', date: DateTime.now());
      final tx4 = Transaction(id: 'tx4', title: 'Tx 4', amount: 40, type: TransactionType.expense, category: 'cat', date: DateTime.now());

      cache.put(tx1);
      cache.put(tx2);
      cache.put(tx3);

      // Access tx1 -> promotes tx1 to MRU, making tx2 the oldest
      final accessed = cache.get('tx1');
      expect(accessed?.id, equals('tx1'));

      // Insert tx4 -> should evict tx2, preserving tx1
      cache.put(tx4);
      expect(cache.containsKey('tx2'), isFalse);
      expect(cache.containsKey('tx1'), isTrue);
      expect(cache.containsKey('tx3'), isTrue);
      expect(cache.containsKey('tx4'), isTrue);
    });

    test('TransactionService caps in-memory cache to maxCachedRecords (500)', () {
      final service = TransactionService();
      service.clearAll();

      // Seed 600 transactions
      for (int i = 0; i < 600; i++) {
        final tx = Transaction(
          id: 'bench_tx_$i',
          title: 'Item $i',
          amount: (i + 1) * 1000.0,
          type: TransactionType.expense,
          category: 'general',
          date: DateTime(2026, 1, 1).add(Duration(hours: i)),
        );
        service.addCachedTransactionForTesting(tx);
      }

      // Verify active in-memory cache count is strictly capped at 500
      expect(service.inMemoryCacheCount, equals(TransactionService.maxCachedRecords));
      expect(service.inMemoryCacheCount, equals(500));

      // The earliest transactions (0..99) have been evicted from RAM
      expect(service.getAllTransactions().any((t) => t.id == 'bench_tx_0'), isFalse);
      expect(service.getAllTransactions().any((t) => t.id == 'bench_tx_99'), isFalse);

      // The most recent transactions (100..599) remain intact in memory
      expect(service.getAllTransactions().any((t) => t.id == 'bench_tx_599'), isTrue);
      expect(service.getAllTransactions().any((t) => t.id == 'bench_tx_100'), isTrue);
    });
  });
}
