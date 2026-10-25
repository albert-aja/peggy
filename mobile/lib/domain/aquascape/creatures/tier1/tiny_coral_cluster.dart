import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class TinyCoralClusterFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_tiny_coral_cluster');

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

    // Rock mound foundation
    final rock = Path()
      ..moveTo(base.dx - 18, base.dy + 2)
      ..lineTo(base.dx + 18, base.dy + 2)
      ..lineTo(base.dx + 14, base.dy - 6)
      ..lineTo(base.dx - 14, base.dy - 6)
      ..close();
    canvas.drawPath(rock, Paint()..color = const Color(0xFF4A148C));

    // Short Lilac / Purple Stony Branchlets: [ox, height, width, tilt]
    final branchlets = [
      [-12.0, 22.0, 5.0, -0.22],
      [-5.0, 30.0, 6.0, -0.06],
      [3.0, 32.0, 6.0, 0.08],
      [11.0, 24.0, 5.0, 0.20],
    ];

    for (final b in branchlets) {
      final ox = b[0];
      final bh = b[1];
      final bw = b[2];
      final tilt = b[3];

      canvas.save();
      canvas.translate(base.dx + ox, base.dy - 4);
      canvas.rotate(tilt);

      final bRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-bw / 2, -bh, bw, bh),
        Radius.circular(bw / 2),
      );

      final bGrad = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: const [
          Color(0xFF8E24AA),
          Color(0xFFBA68C8),
          Color(0xFFE1BEE7), // Luminous lilac growth tip
        ],
      ).createShader(bRect.outerRect);
      canvas.drawRRect(bRect, Paint()..shader = bGrad);

      // Lilac axial coralite tip bead
      canvas.drawCircle(Offset(0, -bh + bw / 2), 1.6, Paint()..color = const Color(0xFFF3E5F5));

      canvas.restore();
    }

    canvas.restore();
  }
}
