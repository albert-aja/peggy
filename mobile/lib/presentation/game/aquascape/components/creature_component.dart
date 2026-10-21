import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/creatures/creature_registry.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';
import 'package:peggy/presentation/game/aquascape/renderers/creature_sprite_painter.dart';

class CreatureComponent extends PositionComponent with TapCallbacks {
  final AquascapeCreatureItem item;
  final void Function(AquascapeCreatureItem) onTapCallback;

  double _animTime = 0.0;
  Vector2 _velocity = Vector2.zero();
  double _targetX = 600;
  double _targetY = 1200;
  double _wanderTimer = 0.0;
  bool _isFacingLeft = false;
  final Random _rng = Random();

  double minBoundY = 0;
  double maxBoundY = 3200;
  final double worldWidth = 1200;

  late final BaseCreatureDef? definition;

  CreatureComponent({
    required this.item,
    required Vector2 initialPosition,
    required this.onTapCallback,
  }) : super(
          position: initialPosition,
          size: Vector2(80, 55),
          anchor: Anchor.center,
          priority: 10,
        ) {
    definition = CreatureRegistry.getDef(item.id);
    _initBounds();
    _pickNewTarget();
  }

  void _initBounds() {
    final layer = EcoLayerConfig.all.firstWhere(
      (l) => l.type == item.preferredLayer,
      orElse: () => EcoLayerConfig.all[1],
    );
    // Allow slight roaming outside preferred layer
    minBoundY = (layer.startY - 150).clamp(50, 3100);
    maxBoundY = (layer.endY + 150).clamp(100, 3150);
  }

  void _pickNewTarget() {
    _targetX = _rng.nextDouble() * (worldWidth - 200) + 100;
    _targetY = _rng.nextDouble() * (maxBoundY - minBoundY) + minBoundY;
    _wanderTimer = _rng.nextDouble() * 5.0 + 3.0; // retarget every 3-8s
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animTime += dt;
    _wanderTimer -= dt;

    if (_wanderTimer <= 0) {
      _pickNewTarget();
    }

    // Steering towards target
    final dir = Vector2(_targetX - position.x, _targetY - position.y);
    final dist = dir.length;

    if (dist > 15) {
      dir.normalize();
      var targetSpeed = item.swimSpeed;

      // Delegate custom speed / thrust to definition if present
      if (definition != null) {
        targetSpeed = definition!.computeSpeed(targetSpeed, _animTime);
      } else if (item.bodyShape == BodyShapeType.seaTurtle) {
        final strokeVel = cos(_animTime * item.oscillationRate * 2.2);
        final thrust = strokeVel > 0 ? (0.6 + strokeVel * 1.4) : 0.35;
        targetSpeed *= thrust;
      }

      final desiredVelocity = dir * targetSpeed;
      _velocity = _velocity * 0.92 + desiredVelocity * 0.08;
      position += _velocity * dt;

      // Custom creature update hook (e.g. bubble emission, special swimming)
      if (definition != null) {
        definition!.updateMovement(this, dt, _animTime);
      }

      // Update facing direction
      if (_velocity.x.abs() > 2) {
        _isFacingLeft = _velocity.x < 0;
      }
    } else {
      _pickNewTarget();
    }

    // Keep within world bounds
    position.x = position.x.clamp(60, worldWidth - 60);
    position.y = position.y.clamp(50, 3150);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final isDeep = position.y > 2000;

    canvas.save();
    // Abyssrium volumetric banking pitch tilt based on vertical glide vector
    final speed = item.swimSpeed > 0 ? item.swimSpeed : 30.0;
    final pitchAngle = (_velocity.y / speed).clamp(-0.8, 0.8) * 0.18;
    canvas.translate(size.x / 2, size.y / 2);
    canvas.rotate(_isFacingLeft ? -pitchAngle : pitchAngle);
    canvas.translate(-size.x / 2, -size.y / 2);

    if (definition != null) {
      definition!.paint(
        canvas,
        Size(size.x, size.y),
        _animTime,
        isFacingLeft: _isFacingLeft,
        isNightOrDeep: isDeep,
      );
    } else {
      CreatureSpritePainter.paintCreature(
        canvas: canvas,
        size: Size(size.x, size.y),
        item: item,
        animTime: _animTime,
        isFacingLeft: _isFacingLeft,
        isNightOrDeep: isDeep,
      );
    }
    canvas.restore();

    // Subtle in-world creature floating name tag (matching mockup)
    final textSpan = TextSpan(
      text: item.name,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.82),
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        shadows: const [
          Shadow(color: Colors.black, blurRadius: 4, offset: Offset(0, 1)),
        ],
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.x - textPainter.width) / 2,
        size.y + 2,
      ),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    onTapCallback(item);
  }
}
