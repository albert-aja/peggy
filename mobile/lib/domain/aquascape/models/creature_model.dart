import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

enum CreatureTier {
  tier1Common,
  tier2Character,
  tier3Majestic,
  specialMythical,
  deepSeaExotic,
}

extension CreatureTierDisplay on CreatureTier {
  String get displayName {
    switch (this) {
      case CreatureTier.tier1Common:
        return 'Tier 1';
      case CreatureTier.tier2Character:
        return 'Tier 2';
      case CreatureTier.tier3Majestic:
        return 'Tier 3';
      case CreatureTier.specialMythical:
        return 'Special';
      case CreatureTier.deepSeaExotic:
        return 'Exotic';
    }
  }
}

enum CreatureCategory {
  fish,
  invertebrate,
  flora,
  mammalRay,
  deepSea,
  mythical,
}

enum BodyShapeType {
  ovalFish,
  streamlinedFish,
  tetraSmall,
  angelfishTriangular,
  seaTurtle,
  pufferfishRound,
  seahorseVertical,
  jellyfishBell,
  mantaRayWinged,
  sharkApex,
  octopusTentacled,
  anglerfishLuminous,
  coralBranch,
  coralBrain,
  coralFan,
  kelpForest,
  mythicalPig,
  mythicalCat,
  whaleSilhouette,
  crustaceanShrimp,
  crabCrawling,
  snailShell,
  seaUrchinSpiny,
  starfishRadial,
  ribbonEelLong,
  dolphinMammal,
  orcaApex,
  anemoneTentacles,
  squidElongated,
  ancientRockMound,
  atlantisRuler,
}

class AquascapeCreatureItem {
  final String id;
  final String name;
  final String scientificName;
  final CreatureTier tier;
  final CreatureCategory category;
  final EcoLayerType preferredLayer;
  final BodyShapeType bodyShape;
  final String description;

  // Visual appearance
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final Color? bioluminescentGlow;
  final double baseScale;
  final double swimSpeed; // pixels per second
  final double oscillationRate; // tail/fin wag speed

  // Economy & Unlocks
  final int pearlCost;
  final int coinCost;
  final bool isDefaultUnlocked;
  final String? imageAssetPath;

  // Runtime / Saved state
  final bool isUnlocked;
  final int quantity;
  final int happiness; // 0..100
  final double? customX;
  final double? customY;

  const AquascapeCreatureItem({
    required this.id,
    required this.name,
    required this.scientificName,
    required this.tier,
    required this.category,
    required this.preferredLayer,
    required this.bodyShape,
    required this.description,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    this.bioluminescentGlow,
    this.baseScale = 1.0,
    this.swimSpeed = 40.0,
    this.oscillationRate = 3.0,
    required this.pearlCost,
    required this.coinCost,
    this.isDefaultUnlocked = false,
    this.imageAssetPath,
    this.isUnlocked = false,
    this.quantity = 0,
    this.happiness = 100,
    this.customX,
    this.customY,
  });

  bool get isFlora =>
      category == CreatureCategory.flora ||
      bodyShape == BodyShapeType.coralBranch ||
      bodyShape == BodyShapeType.coralBrain ||
      bodyShape == BodyShapeType.coralFan ||
      bodyShape == BodyShapeType.kelpForest;

  String get tierName {
    switch (tier) {
      case CreatureTier.tier1Common:
        return 'Tier 1 — Common';
      case CreatureTier.tier2Character:
        return 'Tier 2 — Character';
      case CreatureTier.tier3Majestic:
        return 'Tier 3 — Majestic';
      case CreatureTier.specialMythical:
        return 'Special — Mythical';
      case CreatureTier.deepSeaExotic:
        return 'Abyss — Deep Sea';
    }
  }

  Color get tierColor {
    switch (tier) {
      case CreatureTier.tier1Common:
        return const Color(0xFF4CAF50);
      case CreatureTier.tier2Character:
        return const Color(0xFF2196F3);
      case CreatureTier.tier3Majestic:
        return const Color(0xFFFFB300);
      case CreatureTier.specialMythical:
        return const Color(0xFFE040FB);
      case CreatureTier.deepSeaExotic:
        return const Color(0xFF00E5FF);
    }
  }

  AquascapeCreatureItem copyWith({
    bool? isUnlocked,
    int? quantity,
    int? happiness,
    double? customX,
    double? customY,
    String? imageAssetPath,
  }) {
    return AquascapeCreatureItem(
      id: id,
      name: name,
      scientificName: scientificName,
      tier: tier,
      category: category,
      preferredLayer: preferredLayer,
      bodyShape: bodyShape,
      description: description,
      primaryColor: primaryColor,
      secondaryColor: secondaryColor,
      accentColor: accentColor,
      bioluminescentGlow: bioluminescentGlow,
      baseScale: baseScale,
      swimSpeed: swimSpeed,
      oscillationRate: oscillationRate,
      pearlCost: pearlCost,
      coinCost: coinCost,
      isDefaultUnlocked: isDefaultUnlocked,
      imageAssetPath: imageAssetPath ?? this.imageAssetPath,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      quantity: quantity ?? this.quantity,
      happiness: happiness ?? this.happiness,
      customX: customX ?? this.customX,
      customY: customY ?? this.customY,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'isUnlocked': isUnlocked,
      'quantity': quantity,
      'happiness': happiness,
      'customX': customX,
      'customY': customY,
    };
  }
}
