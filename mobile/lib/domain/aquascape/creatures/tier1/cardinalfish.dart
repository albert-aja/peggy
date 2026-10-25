import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class CardinalfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_cardinalfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    return baseSpeed * (1.0 + 0.12 * sin(animTime * 3.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    component.position.y += sin(animTime * 2.5) * 0.15;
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

    final tailWag = sin(animTime * 8.0) * 0.18;

    // --- 1. Forked Black Tail Fin ---
    canvas.save();
    canvas.translate(center.dx - 18, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -9)
      ..lineTo(-8, 0)
      ..lineTo(-12, 9)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = Colors.black);
    canvas.restore();

    // --- 2. Silver Oval Body ---
    final bodyPath = Path()
      ..moveTo(center.dx + 20, center.dy) // Snout
      ..cubicTo(center.dx + 12, center.dy - 12, center.dx - 6, center.dy - 12, center.dx - 18, center.dy)
      ..cubicTo(center.dx - 6, center.dy + 12, center.dx + 12, center.dy + 12, center.dx + 20, center.dy)
      ..close();

    final bodyGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFECEFF1),
        Color(0xFFCFD8DC),
        Color(0xFF90A4AE),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGrad);

    // Black vertical bars
    final barPaint = Paint()..color = Colors.black;
    canvas.drawRect(Rect.fromLTWH(center.dx + 8, center.dy - 10, 3.5, 20), barPaint);
    canvas.drawRect(Rect.fromLTWH(center.dx - 4, center.dy - 11, 4.0, 22), barPaint);

    // Pearlescent dots
    final pearlPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(center.dx - 2, center.dy - 4), 1.0, pearlPaint);
    canvas.drawCircle(Offset(center.dx - 2, center.dy + 4), 1.0, pearlPaint);
    canvas.drawCircle(Offset(center.dx - 12, center.dy), 1.0, pearlPaint);

    // Large nocturnal eye
    final eyePos = Offset(center.dx + 10, center.dy - 1);
    canvas.drawCircle(eyePos, 3.0, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.4, Paint()..color = const Color(0xFFCFD8DC));
    canvas.drawCircle(Offset(eyePos.dx + 0.5, eyePos.dy - 0.5), 0.5, Paint()..color = Colors.white);

    canvas.restore();
  }
}
