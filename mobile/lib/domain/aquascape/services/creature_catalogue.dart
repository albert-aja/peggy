import 'package:peggy/domain/aquascape/catalogue/special_mythical_items.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

class CreatureCatalogue {
  static final List<AquascapeCreatureItem> _allCollectibles = [
    ...tier1CommonItems,
    ...tier2CharacterItems,
    ...tier3MajesticItems,
    ...specialMythicalItems,
  ];

  static List<AquascapeCreatureItem> get all => _allCollectibles;

  static AquascapeCreatureItem? findById(String id) {
    try {
      return _allCollectibles.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<AquascapeCreatureItem> get defaultStarters =>
      _allCollectibles.where((c) => c.isDefaultUnlocked).toList();

  static List<AquascapeCreatureItem> byTier(CreatureTier tier) =>
      _allCollectibles.where((c) {
        if (tier == CreatureTier.deepSeaExotic) {
          return c.tier == CreatureTier.deepSeaExotic || c.preferredLayer == EcoLayerType.deepOcean;
        }
        return c.tier == tier;
      }).toList();

  static List<AquascapeCreatureItem> byLayer(EcoLayerType layer) =>
      _allCollectibles.where((c) => c.preferredLayer == layer).toList();
}
