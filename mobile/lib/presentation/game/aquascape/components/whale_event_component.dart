import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';
import 'package:peggy/presentation/game/aquascape/renderers/creature_sprite_painter.dart';

class WhaleEventComponent extends PositionComponent {
  double _animTime = 0.0;
  bool isPassing = false;
  double _speed = 22.0;

  static const AquascapeCreatureItem _whaleItem = AquascapeCreatureItem(
    id: 'ambient_whale_silhouette',
    name: 'Ancient Blue Whale',
    scientificName: 'Balaenoptera musculus',
    tier: CreatureTier.tier3Majestic,
    category: CreatureCategory.mammalRay,
    preferredLayer: EcoLayerType.twilight,
    bodyShape: BodyShapeType.whaleSilhouette,
    description: 'A distant, majestic ocean giant.',
    primaryColor: Color(0xFF0D47A1),
    secondaryColor: Color(0xFF1565C0),
    accentColor: Colors.white,
    baseScale: 3.2,
    swimSpeed: 20.0,
    pearlCost: 0,
    coinCost: 0,
  );

  WhaleEventComponent()
      : super(
          position: Vector2(-400, 1500),
          size: Vector2(320, 160),
          anchor: Anchor.center,
          priority: -30, // behind creatures, in front of background
        );

  void triggerWhalePassage() {
    position = Vector2(-400, 1400);
    isPassing = true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isPassing) return;

    _animTime += dt;
    position.x += _speed * dt;

    if (position.x > 1600) {
      isPassing = false; // Finished passing
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (!isPassing) return;

    CreatureSpritePainter.paintCreature(
      canvas: canvas,
      size: Size(size.x, size.y),
      item: _whaleItem,
      animTime: _animTime,
      isFacingLeft: false,
    );
  }
}
