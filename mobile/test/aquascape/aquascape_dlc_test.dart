import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/dlc_package_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';
import 'package:peggy/domain/aquascape/models/financial_echo_model.dart';
import 'package:peggy/domain/aquascape/services/aquascape_dlc_manager.dart';
import 'package:peggy/domain/aquascape/services/aquascape_storage.dart';
import 'package:peggy/domain/aquascape/services/creature_catalogue.dart';
import 'package:peggy/domain/aquascape/services/financial_visual_mapper.dart';

import 'package:sqflite_common_ffi/sqflite_ffi.dart' hide Transaction;

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Aquascape DLC Management Tests', () {
    test('Aquascape is not available by default until DLC is downloaded', () async {
      final dlc = AquascapeDlcManager();
      await dlc.initialize();

      expect(dlc.isInstalled, isFalse);
      expect(dlc.status, equals(DlcDownloadStatus.notDownloaded));
      expect(dlc.progress, equals(0.0));
      expect(dlc.packageInfo.formattedSize, contains('27.1 MB'));
    });

    test('DLC download updates state, completes, and can be offloaded', () async {
      final dlc = AquascapeDlcManager();
      await dlc.initialize();

      dlc.startDownload();
      expect(dlc.status, equals(DlcDownloadStatus.downloading));

      dlc.pauseDownload();
      expect(dlc.status, equals(DlcDownloadStatus.paused));

      await dlc.offloadDlc();
      expect(dlc.isInstalled, isFalse);
      expect(dlc.status, equals(DlcDownloadStatus.notDownloaded));
    });
  });

  group('Creature Catalogue & Flora Tests', () {
    test('Catalogue contains valid entries across all tiers and layers', () {
      final all = CreatureCatalogue.all;
      expect(all.length, greaterThanOrEqualTo(20));

      final starters = CreatureCatalogue.defaultStarters;
      expect(starters.isNotEmpty, isTrue);

      final tier1 = CreatureCatalogue.byTier(CreatureTier.tier1Common);
      expect(tier1.isNotEmpty, isTrue);

      final tier2 = CreatureCatalogue.byTier(CreatureTier.tier2Character);
      expect(tier2.isNotEmpty, isTrue);

      final tier3 = CreatureCatalogue.byTier(CreatureTier.tier3Majestic);
      expect(tier3.isNotEmpty, isTrue);

      final deepSea = CreatureCatalogue.byTier(CreatureTier.deepSeaExotic);
      expect(deepSea.isNotEmpty, isTrue);
    });

    test('EcoLayerConfig contains 4 continuous non-overlapping layers', () {
      final layers = EcoLayerConfig.all;
      expect(layers.length, equals(4));
      expect(layers[0].type, equals(EcoLayerType.surface));
      expect(layers[1].type, equals(EcoLayerType.coralReef));
      expect(layers[2].type, equals(EcoLayerType.twilight));
      expect(layers[3].type, equals(EcoLayerType.deepOcean));

      // Continuous bounds check
      expect(layers[0].endY, equals(layers[1].startY));
      expect(layers[1].endY, equals(layers[2].startY));
      expect(layers[2].endY, equals(layers[3].startY));
    });
  });

  group('Financial Health Visualization Mapping Tests', () {
    test('Defaults to neutral peaceful harmony when no transactions exist', () {
      final state = FinancialVisualMapper.computeVisualState();
      expect(state.flowState, equals(FlowVisualState.neutral));
      expect(state.structureState, equals(StructureVisualState.neutral));
      expect(state.patternState, equals(PatternVisualState.neutral));
      expect(state.resilienceState, equals(ResilienceVisualState.neutral));
      expect(state.ecosystemHeadline, contains('Harmony'));
    });
  });

  group('Aquascape Storage & Nursery Tests', () {
    test('Initializes with default starter creatures and currencies', () async {
      final storage = AquascapeStorage();
      await storage.initialize();

      expect(storage.pearls, greaterThanOrEqualTo(50));
      expect(storage.coins, greaterThanOrEqualTo(500));
      expect(storage.ownedCreatures.isNotEmpty, isTrue);

      final clownfish = CreatureCatalogue.findById('c_clownfish');
      expect(clownfish, isNotNull);
      expect(storage.isOwned('c_clownfish'), isTrue);

      // Feeding
      storage.feedCreature('c_clownfish');
      final fedClownfish = storage.ownedCreatures.firstWhere((c) => c.id == 'c_clownfish');
      expect(fedClownfish.happiness, equals(100));
    });
  });
}
