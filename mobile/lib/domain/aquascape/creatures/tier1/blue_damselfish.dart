import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class BlueDamselfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_blue_damselfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Quick, twitchy bursts typical of reef damselfishes
    final dart = sin(animTime * 6.0) > 0.7 ? 1.6 : 0.85;
    return baseSpeed * dart;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Twitchy micro-adjustments
    component.position.y += sin(animTime * 7.0) * 0.2;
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

    final tailWag = sin(animTime * 14.0) * 0.25;

    // --- 1. Forked Translucent Blue Tail Fin ---
    canvas.save();
    canvas.translate(w * 0.24, center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -10)
      ..lineTo(-8, 0)
      ..lineTo(-12, 10)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFF2979FF));
    canvas.restore();

    // --- 2. Electric Sapphire Oval Body ---
    final bodyPath = Path()
      ..moveTo(w * 0.82, center.dy) // Snout
      ..cubicTo(w * 0.72, center.dy - h * 0.28, w * 0.44, center.dy - h * 0.28, w * 0.26, center.dy - 4)
      ..lineTo(w * 0.22, center.dy)
      ..lineTo(w * 0.26, center.dy + 4)
      ..cubicTo(w * 0.44, center.dy + h * 0.28, w * 0.72, center.dy + h * 0.28, w * 0.82, center.dy)
      ..close();

    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF2979FF), // Electric royal blue
        Color(0xFF00B0FF), // Neon cyan highlight
        Color(0xFF0D47A1), // Deep navy underbelly
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Glowing electric blue margin dots
    final dotPaint = Paint()..color = const Color(0xFF80D8FF);
    canvas.drawCircle(Offset(w * 0.60, center.dy - h * 0.16), 1.2, dotPaint);
    canvas.drawCircle(Offset(w * 0.52, center.dy - h * 0.18), 1.2, dotPaint);
    canvas.drawCircle(Offset(w * 0.44, center.dy - h * 0.16), 1.2, dotPaint);

    // --- 3. Dorsal & Ventral Fins ---
    final dorsalPath = Path()
      ..moveTo(w * 0.60, center.dy - h * 0.24)
      ..lineTo(w * 0.34, center.dy - h * 0.36)
      ..lineTo(w * 0.32, center.dy - h * 0.20)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF0091EA));

    // --- 4. Eye & Snout ---
    final eyePos = Offset(w * 0.72, center.dy - 3);
    canvas.drawCircle(eyePos, 3.2, Paint()..color = Colors.black);
    canvas.drawCircle(eyePos, 1.8, Paint()..color = const Color(0xFF00E5FF));
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.7, Paint()..color = Colors.white);

    canvas.restore();
  }
}
