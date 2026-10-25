import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BabySeahorseCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_baby_seahorse');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Gentle bobbing and rapid dorsal flutter
    return baseSpeed * (1.0 + 0.12 * sin(animTime * 5.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 4.0) * 0.22;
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

    final finFlutter = sin(animTime * 18.0) * 0.35;
    final tailCurl = sin(animTime * 3.5) * 0.12;

    // --- 1. Tiny Curled Prehensile Tail ---
    canvas.save();
    canvas.translate(center.dx - 2, center.dy + 8);
    canvas.rotate(tailCurl);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..cubicTo(2, 6, 8, 12, 4, 16)
      ..cubicTo(0, 18, -4, 14, -2, 10)
      ..cubicTo(0, 8, 4, 10, 2, 12);
    final tailPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(tailPath, tailPaint);
    canvas.restore();

    // --- 2. Curved Golden Body / Belly ---
    final bodyPath = Path()
      ..moveTo(center.dx - 2, center.dy + 8)
      ..cubicTo(center.dx + 8, center.dy + 4, center.dx + 8, center.dy - 4, center.dx, center.dy - 6)
      ..cubicTo(center.dx - 2, center.dy - 8, center.dx - 2, center.dy - 12, center.dx + 2, center.dy - 16) // Head base
      ..lineTo(center.dx + 8, center.dy - 16) // Snout
      ..lineTo(center.dx + 2, center.dy - 13)
      ..lineTo(center.dx - 4, center.dy - 14) // Coronet
      ..cubicTo(center.dx - 6, center.dy - 6, center.dx - 4, center.dy + 2, center.dx - 2, center.dy + 8)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFFFF9C4), // Golden sunshine highlight
        Color(0xFFFFD54F),
        Color(0xFFFFB300),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Cute tiny coronet crown
    canvas.drawCircle(Offset(center.dx - 3, center.dy - 15), 1.5, Paint()..color = const Color(0xFFFFD54F));

    // --- 3. Rapid Flutter Dorsal Fin ---
    canvas.save();
    canvas.translate(center.dx - 5, center.dy);
    canvas.rotate(finFlutter);
    final dorsalPath = Path()
      ..moveTo(0, -5)
      ..lineTo(-6, 0)
      ..lineTo(0, 5)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = Colors.white.withAlpha(210));
    canvas.restore();

    // Cute big baby eye
    final eyePos = Offset(center.dx, center.dy - 14);
    canvas.drawCircle(eyePos, 2.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.0, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawCircle(Offset(eyePos.dx + 0.4, eyePos.dy - 0.4), 0.5, Paint()..color = Colors.white);

    canvas.restore();
  }
}
