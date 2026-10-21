import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class CleanerShrimpCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_cleaner_shrimp');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Backward flick scurry
    final flick = sin(animTime * 4.0) > 0.7 ? 1.6 : 0.8;
    return baseSpeed * flick;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Micro hops
    component.position.y += sin(animTime * 6.0) * 0.2;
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

    final antennaSway = sin(animTime * 3.0);

    // --- 1. Long White Swaying Antennae (4 antennae) ---
    final antPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    final headPos = Offset(w * 0.74, center.dy - 2);

    // Forward long antennae
    final ant1 = Path()
      ..moveTo(headPos.dx, headPos.dy)
      ..cubicTo(
        w * 0.90,
        headPos.dy - 12 + antennaSway * 6,
        w * 1.05,
        headPos.dy - 18 - antennaSway * 8,
        w * 1.15,
        headPos.dy - 22,
      );
    canvas.drawPath(ant1, antPaint);

    final ant2 = Path()
      ..moveTo(headPos.dx, headPos.dy)
      ..cubicTo(
        w * 0.88,
        headPos.dy + 8 - antennaSway * 6,
        w * 1.02,
        headPos.dy + 14 + antennaSway * 6,
        w * 1.12,
        headPos.dy + 18,
      );
    canvas.drawPath(ant2, antPaint);

    // Backward sweeping antenna
    final ant3 = Path()
      ..moveTo(headPos.dx, headPos.dy)
      ..cubicTo(
        w * 0.60,
        headPos.dy - 22 + antennaSway * 4,
        w * 0.40,
        headPos.dy - 26,
        w * 0.20,
        headPos.dy - 20,
      );
    canvas.drawPath(ant3, antPaint);

    // --- 2. Slender Arched Shrimp Abdomen ---
    final bodyPath = Path()
      ..moveTo(headPos.dx + 6, headPos.dy) // Rostrum beak
      ..lineTo(headPos.dx, headPos.dy - 4)
      ..cubicTo(w * 0.55, center.dy - h * 0.25, w * 0.38, center.dy - h * 0.18, w * 0.20, center.dy + 4)
      ..lineTo(w * 0.20, center.dy + 8)
      ..cubicTo(w * 0.38, center.dy + h * 0.08, w * 0.55, center.dy + 6, headPos.dx, headPos.dy + 4)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = const Color(0xFFD50000));

    // Pure white dorsal racing stripe
    final stripePath = Path()
      ..moveTo(headPos.dx + 4, headPos.dy - 1)
      ..cubicTo(w * 0.55, center.dy - h * 0.23, w * 0.38, center.dy - h * 0.16, w * 0.20, center.dy + 5)
      ..lineTo(w * 0.20, center.dy + 7)
      ..cubicTo(w * 0.38, center.dy - h * 0.12, w * 0.55, center.dy - h * 0.18, headPos.dx, headPos.dy + 1)
      ..close();
    canvas.drawPath(stripePath, Paint()..color = Colors.white);

    // --- 3. Walking Legs & White-Tipped Pincer Claws ---
    final legPaint = Paint()
      ..color = const Color(0xFFFF5252)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    for (int l = 0; l < 4; l++) {
      final lx = w * 0.42 + (l * 8);
      final legTwitch = sin(animTime * 10.0 + l) * 2.0;
      canvas.drawLine(
        Offset(lx, center.dy + 4),
        Offset(lx - 4 + legTwitch, center.dy + 18),
        legPaint,
      );
    }

    // Front white pincer claws
    final clawX = headPos.dx - 2;
    final clawY = headPos.dy + 6;
    final clawTwitch = sin(animTime * 5.0) * 3.0;
    canvas.drawLine(Offset(clawX, clawY), Offset(clawX + 8, clawY + 8 + clawTwitch), legPaint);
    canvas.drawCircle(Offset(clawX + 9, clawY + 8 + clawTwitch), 1.6, Paint()..color = Colors.white);

    // Black shiny eye stalk
    final eyePos = Offset(headPos.dx - 2, headPos.dy - 5);
    canvas.drawCircle(eyePos, 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(eyePos.dx + 0.5, eyePos.dy - 0.5), 0.7, Paint()..color = Colors.white);

    canvas.restore();
  }
}
