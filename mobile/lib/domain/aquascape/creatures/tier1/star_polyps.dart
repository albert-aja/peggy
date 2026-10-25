import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class StarPolypsFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'f_star_polyps');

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

    // --- 1. Purple Encrusting Mat Base ---
    final matRect = Rect.fromCenter(center: Offset(base.dx, base.dy - 2), width: 34, height: 10);
    canvas.drawOval(matRect, Paint()..color = const Color(0xFF4A148C));

    // --- 2. Multiple Fluorescent Green Star Polyps ---
    final polypBases = [
      Offset(base.dx - 10, base.dy - 10),
      Offset(base.dx - 4, base.dy - 18),
      Offset(base.dx + 4, base.dy - 16),
      Offset(base.dx + 11, base.dy - 9),
    ];

    for (int p = 0; p < polypBases.length; p++) {
      final pos = polypBases[p];
      final wave = sin(animTime * 2.8 + p * 0.9) * 0.15;

      // Polyp stalk
      canvas.drawLine(
        Offset(pos.dx, base.dy - 3),
        pos,
        Paint()
          ..color = const Color(0xFF6A1B9A)
          ..strokeWidth = 2.0,
      );

      // Star Polyp Flower (8 radiating pinnules)
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(wave);

      const petals = 8;
      final petalPaint = Paint()
        ..color = const Color(0xFF76FF03)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;

      for (int i = 0; i < petals; i++) {
        final a = i * (2 * pi / petals);
        canvas.drawLine(Offset.zero, Offset(cos(a) * 5.5, sin(a) * 5.5), petalPaint);
      }

      // White oral center dot
      canvas.drawCircle(Offset.zero, 1.2, Paint()..color = Colors.white);

      canvas.restore();
    }

    canvas.restore();
  }
}
