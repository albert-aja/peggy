import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SeaUrchinCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_sea_urchin');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    return baseSpeed * (0.9 + 0.1 * sin(animTime * 1.5));
  }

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
    final center = Offset(w / 2, h / 2);

    canvas.save();
    canvas.scale(item.baseScale, item.baseScale);
    canvas.translate(w * 0.5 * (1.0 - item.baseScale) / item.baseScale, h * 0.5 * (1.0 - item.baseScale) / item.baseScale);

    // --- 1. Radiating Long Needle Spines ---
    const spineCount = 24;
    final spinePaint = Paint()
      ..color = const Color(0xFF1B1B1B)
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < spineCount; i++) {
      final baseAngle = i * (2 * pi / spineCount);
      final spineWiggle = sin(animTime * 2.0 + i * 0.5) * 0.08;
      final curAngle = baseAngle + spineWiggle;

      final spineLen = (18.0 + (i % 3) * 4.0);
      final sx = center.dx + cos(curAngle) * spineLen;
      final sy = center.dy + sin(curAngle) * spineLen;

      canvas.drawLine(center, Offset(sx, sy), spinePaint);
    }

    // --- 2. Central Test (Body Shell Sphere) ---
    final testRadius = 9.0;
    final testRect = Rect.fromCircle(center: center, radius: testRadius);
    final testGrad = RadialGradient(
      center: const Alignment(-0.2, -0.2),
      radius: 0.8,
      colors: const [
        Color(0xFF424242), // Charcoal highlight
        Color(0xFF212121),
        Colors.black,
      ],
    ).createShader(testRect);
    canvas.drawCircle(center, testRadius, Paint()..shader = testGrad);

    // --- 3. Iridescent Anal Cone & Orange Ring ---
    canvas.drawCircle(center, 3.2, Paint()..color = const Color(0xFFFF6D00));
    canvas.drawCircle(center, 1.8, Paint()..color = Colors.black);

    // Cyan iridescent dot ring
    const dotCount = 5;
    final dotPaint = Paint()..color = const Color(0xFF40C4FF);
    for (int i = 0; i < dotCount; i++) {
      final angle = i * (2 * pi / dotCount);
      final dx = center.dx + cos(angle) * 5.5;
      final dy = center.dy + sin(angle) * 5.5;
      canvas.drawCircle(Offset(dx, dy), 0.9, dotPaint);
    }

    canvas.restore();
  }
}
