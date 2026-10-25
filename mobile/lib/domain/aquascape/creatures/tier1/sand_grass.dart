import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SandGrassFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_sand_grass');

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

    // Rhizome runner
    canvas.drawLine(
      Offset(base.dx - 18, base.dy),
      Offset(base.dx + 18, base.dy),
      Paint()
        ..color = const Color(0xFF388E3C)
        ..strokeWidth = 1.4,
    );

    // Pairs of delicate paddle leaves: [ox, height, spread, spd]
    final nodes = [
      [-10.0, 24.0, 1.4],
      [0.0, 32.0, 1.6],
      [10.0, 26.0, 1.5],
    ];

    for (int n = 0; n < nodes.length; n++) {
      final node = nodes[n];
      final ox = node[0];
      final fh = node[1];
      final spd = node[2];

      final sway = sin(animTime * spd + n) * 0.15;

      canvas.save();
      canvas.translate(base.dx + ox, base.dy);
      canvas.rotate(sway);

      // Petiole stalk
      canvas.drawLine(Offset.zero, Offset(0, -fh * 0.5), Paint()..color = const Color(0xFF4CAF50)..strokeWidth = 1.2);

      // Left paddle
      final p1 = Path()
        ..moveTo(0, -fh * 0.5)
        ..cubicTo(-6, -fh * 0.65, -8, -fh * 0.9, -4, -fh)
        ..cubicTo(-2, -fh * 0.85, 0, -fh * 0.65, 0, -fh * 0.5);
      canvas.drawPath(p1, Paint()..color = const Color(0xFF81C784));

      // Right paddle
      final p2 = Path()
        ..moveTo(0, -fh * 0.5)
        ..cubicTo(6, -fh * 0.65, 8, -fh * 0.9, 4, -fh)
        ..cubicTo(2, -fh * 0.85, 0, -fh * 0.65, 0, -fh * 0.5);
      canvas.drawPath(p2, Paint()..color = const Color(0xFFA5D6A7));

      canvas.restore();
    }

    canvas.restore();
  }
}
