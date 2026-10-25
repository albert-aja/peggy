import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class RedSeaweedFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_red_seaweed');

  @override
  double computeSpeed(double baseSpeed, double animTime) => 0.0;

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {}

  @override
  void paint(
    Canvas canvas,
    Size size,
    double animTime, {
    bool isFacingLeft = false,
    bool isNightOrDeep = false,
  }) {
    final w = size.width;
    final h = size.height;
    final base = Offset(w / 2, h * 0.90);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.90 * (1.0 - item.baseScale) / item.baseScale);

    // Stems & Branching Fronds: [offsetAngle, length, tilt]
    final fronds = [
      [-0.35, 42.0, 1.4],
      [-0.15, 52.0, 1.6],
      [0.08, 48.0, 1.5],
      [0.30, 38.0, 1.7],
    ];

    for (int i = 0; i < fronds.length; i++) {
      final f = fronds[i];
      final angle = f[0];
      final fLen = f[1];
      final spd = f[2];

      final sway = sin(animTime * spd + i * 0.8) * 0.16;

      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(angle + sway);

      final path = Path()
        ..moveTo(-3, 0)
        ..cubicTo(-4, -fLen * 0.4, -6, -fLen * 0.7, 0, -fLen)
        ..cubicTo(6, -fLen * 0.7, 4, -fLen * 0.4, 3, 0)
        ..close();

      final grad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFF880E4F),
          Color(0xFFC62828), // Crimson red macroalgae
          Color(0xFFEF5350), // Translucent tip
        ],
      ).createShader(path.getBounds());
      canvas.drawPath(path, Paint()..shader = grad);

      // Branching side pinnae
      for (double y = -fLen * 0.3; y > -fLen * 0.8; y -= 8.0) {
        final bWave = sin(animTime * 3.0 + y) * 1.5;
        canvas.drawLine(Offset(0, y), Offset(8, y - 4 + bWave), Paint()..color = const Color(0xFFE53935)..strokeWidth = 1.4);
        canvas.drawLine(Offset(0, y - 4), Offset(-8, y - 8 - bWave), Paint()..color = const Color(0xFFE53935)..strokeWidth = 1.4);
      }

      canvas.restore();
    }

    canvas.restore();
  }
}
