import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';

// Special / Mythical
import 'package:peggy/domain/aquascape/creatures/special/atlantis_guardian.dart';
import 'package:peggy/domain/aquascape/creatures/special/atlantis_king.dart';
import 'package:peggy/domain/aquascape/creatures/special/diving_pig.dart';
import 'package:peggy/domain/aquascape/creatures/special/robo_fish.dart';
import 'package:peggy/domain/aquascape/creatures/special/spirit_jelly.dart';
import 'package:peggy/domain/aquascape/creatures/special/submarine_cat.dart';
import 'package:peggy/domain/aquascape/creatures/special/treasure_crab.dart';

// Tier 3 — Majestic Giants & Flora
import 'package:peggy/domain/aquascape/creatures/tier3/blooming_anemone.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/dolphin.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/giant_octopus.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/golden_sea_fan.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/golden_turtle.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/manta_ray.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/orca.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/rainbow_coral.dart';
import 'package:peggy/domain/aquascape/creatures/tier3/whale_shark.dart';

// Tier 2 — Character Ecosystem & Corals
import 'package:peggy/domain/aquascape/creatures/tier2/anemone.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/brain_coral.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/fan_coral.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/lionfish.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/mantis_shrimp.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/octopus.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/pufferfish.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/ribbon_eel.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/sea_turtle.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/seahorse.dart';
import 'package:peggy/domain/aquascape/creatures/tier2/squid.dart';

// Tier 1 — Common Ecosystem & Flora
import 'package:peggy/domain/aquascape/creatures/tier1/blue_damselfish.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/bubble_coral.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/cleaner_shrimp.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/clownfish.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/firefish.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/goby_fish.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/green_seaweed.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/hermit_crab.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/soft_coral_pink.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/starfish.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/tiny_jellyfish.dart';
import 'package:peggy/domain/aquascape/creatures/tier1/tube_coral.dart';

class CreatureRegistry {
  static final Map<String, BaseCreatureDef> _registry = {
    // 🟡 Special / Mythical (7)
    'c_atlantis_king': AtlantisKingCreature(),
    'c_atlantis_guardian': AtlantisGuardianCreature(),
    'c_diving_pig': DivingPigCreature(),
    'c_submarine_cat': SubmarineCatCreature(),
    'c_robo_fish': RoboFishCreature(),
    'c_treasure_crab': TreasureCrabCreature(),
    'c_spirit_jelly': SpiritJellyCreature(),

    // 🟣 Tier 3 — Majestic Giants & Corals (9)
    'c_manta_ray': MantaRayCreature(),
    'c_whale_shark': WhaleSharkCreature(),
    'c_dolphin': DolphinCreature(),
    'c_orca': OrcaCreature(),
    'c_golden_turtle': GoldenTurtleCreature(),
    'c_giant_octopus': GiantOctopusCreature(),
    'f_blooming_anemone': BloomingAnemoneFlora(),
    'f_rainbow_coral_cluster': RainbowCoralFlora(),
    'f_golden_sea_fan': GoldenSeaFanFlora(),

    // 🔵 Tier 2 — Character Ecosystem & Corals (11)
    'c_sea_turtle': SeaTurtleCreature(),
    'c_octopus': OctopusCreature(),
    'c_pufferfish': PufferfishCreature(),
    'c_lionfish': LionfishCreature(),
    'c_seahorse': SeahorseCreature(),
    'c_ribbon_eel': RibbonEelCreature(),
    'c_squid': SquidCreature(),
    'c_mantis_shrimp': MantisShrimpCreature(),
    'f_anemone': AnemoneFlora(),
    'f_fan_coral': FanCoralFlora(),
    'f_brain_coral': BrainCoralFlora(),

    // 🟢 Tier 1 — Common Ecosystem & Flora (12)
    'c_clownfish': ClownfishCreature(),
    'c_tiny_jellyfish': TinyJellyfishCreature(),
    'c_blue_damselfish': BlueDamselfishCreature(),
    'c_goby_fish': GobyFishCreature(),
    'c_firefish': FirefishCreature(),
    'c_cleaner_shrimp': CleanerShrimpCreature(),
    'c_hermit_crab': HermitCrabCreature(),
    'f_starfish': StarfishCreature(),
    'f_soft_coral_pink': SoftCoralPinkFlora(),
    'f_bubble_coral': BubbleCoralFlora(),
    'f_tube_coral': TubeCoralFlora(),
    'f_green_seaweed': GreenSeaweedFlora(),
  };

  /// Register an individual creature definition
  static void register(BaseCreatureDef def) {
    _registry[def.item.id] = def;
  }

  /// Get custom creature definition by ID, or null if using procedural fallback
  static BaseCreatureDef? getDef(String id) => _registry[id];

  /// Check whether an individual definition exists for this ID
  static bool hasDef(String id) => _registry.containsKey(id);

  /// Return all registered custom creature definitions
  static List<BaseCreatureDef> getAllDefs() => _registry.values.toList();
}
