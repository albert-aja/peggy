import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SeahorseCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_seahorse');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Upright flutter hover
    return baseSpeed * (0.9 + 0.2 * sin(animTime * 4.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Gentle vertical bobbing characteristic of seahorses
    component.position.y += sin(animTime * 3.5) * 0.35;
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

    final bob = sin(animTime * 3.5) * 2.0;
    final finFlutter = sin(animTime * 28.0) * 0.35;

    // --- 1. Rapid Hummingbird Dorsal Fin on Back ---
    final finX = center.dx - 10;
    final finY = center.dy + 4;
    canvas.save();
    canvas.translate(finX, finY);
    canvas.rotate(finFlutter);
    final finPath = Path()
      ..moveTo(0, -10)
      ..cubicTo(-8, -12, -12, 0, -8, 12)
      ..lineTo(0, 8)
      ..close();
    canvas.drawPath(finPath, Paint()..color = const Color(0xFFFFCC80).withOpacity(0.65));
    canvas.drawPath(
      finPath,
      Paint()
        ..color = const Color(0xFFFF9800)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.restore();

    // --- 2. Upright S-Curved Body with Coiled Tail ---
    final bodyPath = Path()
      // Coronet crown on top of head
      ..moveTo(center.dx - 2, center.dy - h * 0.42 + bob)
      ..lineTo(center.dx - 4, center.dy - h * 0.48 + bob)
      ..lineTo(center.dx + 2, center.dy - h * 0.45 + bob)
      ..lineTo(center.dx + 4, center.dy - h * 0.48 + bob)
      ..lineTo(center.dx + 6, center.dy - h * 0.40 + bob)
      // Snout
      ..lineTo(center.dx + 18, center.dy - h * 0.34 + bob) // Tubular snout
      ..lineTo(center.dx + 18, center.dy - h * 0.30 + bob)
      ..lineTo(center.dx + 8, center.dy - h * 0.28 + bob)
      // Throat arch & puffed belly
      ..cubicTo(
        center.dx + 14,
        center.dy - h * 0.15 + bob,
        center.dx + 16,
        center.dy + h * 0.10 + bob,
        center.dx + 6,
        center.dy + h * 0.22 + bob,
      )
      // Tail curving backwards and into a spiral
      ..cubicTo(
        center.dx - 2,
        center.dy + h * 0.32 + bob,
        center.dx - 12,
        center.dy + h * 0.42 + bob,
        center.dx - 4,
        center.dy + h * 0.48 + bob,
      )
      ..cubicTo(
        center.dx + 4,
        center.dy + h * 0.44 + bob,
        center.dx - 2,
        center.dy + h * 0.36 + bob,
        center.dx - 6,
        center.dy + h * 0.24 + bob,
      )
      // Back curve up to neck
      ..cubicTo(
        center.dx - 12,
        center.dy + h * 0.08 + bob,
        center.dx - 8,
        center.dy - h * 0.15 + bob,
        center.dx - 2,
        center.dy - h * 0.42 + bob,
      )
      ..close();

    final bodyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFFFFB74D), // Tangerine orange top
        Color(0xFFFF9800), // Vibrant amber
        Color(0xFFF57C00), // Deep ochre tail
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Armor segment rings along body
    final ringPaint = Paint()
      ..color = const Color(0xFFFFE0B2).withOpacity(0.7)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    for (int r = 0; r < 6; r++) {
      final ry = center.dy - h * 0.15 + (r * 7.0) + bob;
      canvas.drawLine(Offset(center.dx - 6, ry), Offset(center.dx + 10, ry), ringPaint);
    }

    // --- 3. Expressive Eye ---
    final eyePos = Offset(center.dx + 3, center.dy - h * 0.34 + bob);
    canvas.drawCircle(eyePos, 3.0, Paint()..color = const Color(0xFFE65100));
    canvas.drawCircle(eyePos, 1.8, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(eyePos.dx + 0.6, eyePos.dy - 0.6), 0.8, Paint()..color = Colors.white);

    canvas.restore();
  }
}
