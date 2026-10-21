import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class AnemoneFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'f_anemone');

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
    final center = Offset(w / 2, h * 0.65);

    final breathe = sin(animTime * 2.4) * 0.08;

    // --- 1. Pedal Column Trunk ---
    final trunkPath = Path()
      ..moveTo(center.dx - 18, h * 0.90)
      ..lineTo(center.dx - 12, center.dy + 8)
      ..lineTo(center.dx + 12, center.dy + 8)
      ..lineTo(center.dx + 18, h * 0.90)
      ..close();
    canvas.drawPath(trunkPath, Paint()..color = const Color(0xFF8E24AA));

    // --- 2. Neon Green Oral Disc ---
    final discRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + 2),
      width: (w * 0.44) * (1.0 + breathe),
      height: (h * 0.16) * (1.0 + breathe),
    );
    canvas.drawOval(discRect, Paint()..color = const Color(0xFF00E676));
    // Oral mouth slit
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx, center.dy + 2), width: 8, height: 3),
      Paint()..color = const Color(0xFF1B5E20),
    );

    // --- 3. Waving Purple Tentacles with Neon Tips (18 tentacles) ---
    final tentacleCount = 18;
    final tRadiusX = (w * 0.22) * (1.0 + breathe);
    final tRadiusY = (h * 0.08) * (1.0 + breathe);

    final tPaint = Paint()
      ..color = const Color(0xFFAB47BC)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final tipPaint = Paint()..color = const Color(0xFFE1BEE7);

    for (int t = 0; t < tentacleCount; t++) {
      final angle = (t / tentacleCount.toDouble()) * (2 * pi);
      final originX = center.dx + cos(angle) * tRadiusX;
      final originY = center.dy + 2 + sin(angle) * tRadiusY;

      final tLen = h * 0.38 + (sin(t * 1.5) * 6);
      final wave = sin(animTime * 4.0 + t * 0.6) * 7.0;

      final tPath = Path()..moveTo(originX, originY);
      final targetX = originX + cos(angle) * 8 + wave;
      final targetY = originY - tLen;

      tPath.quadraticBezierTo(
        originX + wave * 0.5,
        originY - tLen * 0.5,
        targetX,
        targetY,
      );
      canvas.drawPath(tPath, tPaint);

      // Bulbous glowing tip
      canvas.drawCircle(Offset(targetX, targetY), 2.0, tipPaint);
    }
  }
}
