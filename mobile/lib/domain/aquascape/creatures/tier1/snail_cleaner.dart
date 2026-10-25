import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SnailCleanerCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_snail_cleaner');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Continuous slow, steady crawl
    return baseSpeed * (0.95 + 0.05 * sin(animTime * 1.5));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Smooth gliding along glass/rocks
  }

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
    if (isFacingLeft) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(item.baseScale, item.baseScale);

    final tentacleWave = sin(animTime * 3.0) * 0.15;
    final footRipple = sin(animTime * 4.0) * 0.5;

    // --- 1. Muscular Gliding Foot (Ventral) ---
    final footRect = Rect.fromCenter(center: Offset(center.dx + 4, center.dy + 8), width: 30, height: 8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(footRect, const Radius.circular(4)),
      Paint()..color = const Color(0xFFD7CCC8),
    );

    // Foot ripple line
    final ripplePath = Path()
      ..moveTo(center.dx - 10, center.dy + 12)
      ..quadraticBezierTo(center.dx + footRipple, center.dy + 10, center.dx + 18, center.dy + 12);
    canvas.drawPath(
      ripplePath,
      Paint()
        ..color = const Color(0xFFBCAAA4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // --- 2. Head & Sensory Eyestalk Tentacles ---
    final headPos = Offset(center.dx + 16, center.dy + 6);
    canvas.drawCircle(headPos, 4.0, Paint()..color = const Color(0xFFD7CCC8));

    // Two sensory tentacles
    final t1 = Path()
      ..moveTo(headPos.dx + 2, headPos.dy - 2)
      ..quadraticBezierTo(headPos.dx + 8, headPos.dy - 8 + tentacleWave * 4, headPos.dx + 12, headPos.dy - 10 + tentacleWave * 6);
    final t2 = Path()
      ..moveTo(headPos.dx + 3, headPos.dy + 1)
      ..quadraticBezierTo(headPos.dx + 9, headPos.dy + 2 - tentacleWave * 3, headPos.dx + 13, headPos.dy + 1 - tentacleWave * 5);
    final tentaclePaint = Paint()
      ..color = const Color(0xFFA1887F)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(t1, tentaclePaint);
    canvas.drawPath(t2, tentaclePaint);

    // Tiny eye at tentacle base
    canvas.drawCircle(Offset(headPos.dx + 1, headPos.dy - 2), 1.0, Paint()..color = Colors.black);

    // --- 3. Turbinate Spiraled Conical Shell ---
    final shellPath = Path()
      ..moveTo(center.dx + 8, center.dy + 4)
      ..lineTo(center.dx + 10, center.dy - 6)
      ..lineTo(center.dx - 2, center.dy - 14)
      ..lineTo(center.dx - 16, center.dy - 8)
      ..lineTo(center.dx - 18, center.dy + 2)
      ..lineTo(center.dx - 8, center.dy + 6)
      ..close();

    final shellGrad = RadialGradient(
      center: const Alignment(-0.2, -0.2),
      radius: 0.8,
      colors: const [
        Color(0xFFBCAAA4), // Apex pearlescent beige
        Color(0xFF8D6E63), // Brown spiral whorl
        Color(0xFF4E342E),
      ],
    ).createShader(shellPath.getBounds());
    canvas.drawPath(shellPath, Paint()..shader = shellGrad);

    // Spiral Whorl Ridges
    final whorlPaint = Paint()
      ..color = const Color(0xFF3E2723)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final whorl = Path()
      ..moveTo(center.dx - 14, center.dy - 4)
      ..quadraticBezierTo(center.dx - 8, center.dy - 12, center.dx - 2, center.dy - 10)
      ..quadraticBezierTo(center.dx + 4, center.dy - 8, center.dx + 6, center.dy - 2)
      ..quadraticBezierTo(center.dx + 2, center.dy + 4, center.dx - 4, center.dy + 4);
    canvas.drawPath(whorl, whorlPaint);

    canvas.restore();
  }
}
