import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class CrownCoralFlora extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'f_crown_coral');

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

    final breathe = sin(animTime * 1.1) * 0.03;

    // --- 1. Basal Rock Stem ---
    final stemPath = Path()
      ..moveTo(base.dx - 10, base.dy)
      ..lineTo(base.dx + 10, base.dy)
      ..lineTo(base.dx + 7, base.dy - 16)
      ..lineTo(base.dx - 7, base.dy - 16)
      ..close();
    canvas.drawPath(stemPath, Paint()..color = const Color(0xFFF57F17));

    // --- 2. Flared Golden Chalice Cup ---
    final cupPath = Path()
      ..moveTo(base.dx - 7, base.dy - 16)
      ..cubicTo(base.dx - 22, base.dy - 22, base.dx - 32, base.dy - 34, base.dx - 34, base.dy - 44 * (1.0 + breathe))
      ..cubicTo(base.dx - 15, base.dy - 38 * (1.0 + breathe), base.dx + 15, base.dy - 38 * (1.0 + breathe), base.dx + 34, base.dy - 44 * (1.0 + breathe))
      ..cubicTo(base.dx + 32, base.dy - 34, base.dx + 22, base.dy - 22, base.dx + 7, base.dy - 16)
      ..close();

    final cupGrad = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: const [
        Color(0xFFFF8F00), // Amber pedestal
        Color(0xFFFFB300), // Rich golden chalice
        Color(0xFFFFD54F), // Luminous crest
      ],
    ).createShader(cupPath.getBounds());
    canvas.drawPath(cupPath, Paint()..shader = cupGrad);

    // --- 3. Scalloped Crown Rim Petals ---
    final rimY = base.dy - 42 * (1.0 + breathe);
    final crownPath = Path();
    const petalCount = 7;
    const rimWidth = 66.0;
    final startX = base.dx - rimWidth / 2;

    crownPath.moveTo(startX, rimY);
    for (int i = 0; i < petalCount; i++) {
      final pStartX = startX + (i * (rimWidth / petalCount));
      final pMidX = pStartX + (rimWidth / petalCount) / 2;
      final pEndX = pStartX + (rimWidth / petalCount);
      crownPath.quadraticBezierTo(pMidX, rimY - 5.0, pEndX, rimY);
    }
    canvas.drawPath(
      crownPath,
      Paint()
        ..color = const Color(0xFFFFF9C4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Inner chalice bowl shadow
    final innerBowl = Path()
      ..moveTo(base.dx - 28, rimY)
      ..quadraticBezierTo(base.dx, rimY + 8, base.dx + 28, rimY)
      ..quadraticBezierTo(base.dx, rimY - 2, base.dx - 28, rimY);
    canvas.drawPath(innerBowl, Paint()..color = const Color(0xFFE65100).withAlpha(120));

    // Marine snow / pearl speckles inside chalice
    final sparklePaint = Paint()..color = Colors.white.withAlpha(200);
    for (int i = 0; i < 5; i++) {
      final sx = base.dx - 16 + i * 8.0;
      canvas.drawCircle(Offset(sx, rimY + 2 + sin(i * 1.5) * 2), 1.0, sparklePaint);
    }

    canvas.restore();
  }
}
