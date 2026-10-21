import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/renderers/creature_sprite_painter.dart';

class FloraComponent extends PositionComponent with TapCallbacks {
  final AquascapeCreatureItem item;
  final void Function(AquascapeCreatureItem) onTapCallback;
  double _animTime = 0.0;

  FloraComponent({
    required this.item,
    required Vector2 position,
    required this.onTapCallback,
  }) : super(
          position: position,
          size: Vector2(70, 90),
          anchor: Anchor.bottomCenter,
          priority: 5,
        );

  @override
  void update(double dt) {
    super.update(dt);
    _animTime += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    CreatureSpritePainter.paintCreature(
      canvas: canvas,
      size: Size(size.x, size.y),
      item: item,
      animTime: _animTime,
      isFacingLeft: false,
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    onTapCallback(item);
  }
}
