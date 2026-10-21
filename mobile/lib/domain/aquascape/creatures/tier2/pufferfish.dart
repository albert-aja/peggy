import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class PufferfishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_pufferfish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // When puffed, moves much slower; otherwise rapid tiny flutter bursts
    final puffCycle = sin(animTime * 1.5);
    final isPuffed = puffCycle > 0.4;
    return isPuffed ? baseSpeed * 0.4 : baseSpeed * (0.8 + 0.3 * sin(animTime * 8.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Buoyant bobbing
    component.position.y += sin(animTime * 3.0) * 0.25;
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

    // Puffed inflation cycle
    final puffCycle = sin(animTime * 1.5);
    final puffFrac = (puffCycle.clamp(0.2, 1.0) - 0.2) / 0.8;
    final isPuffed = puffCycle > 0.2;

    final bodyScaleX = 1.0 + 0.35 * puffFrac;
    final bodyScaleY = 1.0 + 0.50 * puffFrac;

    final finFlutter = sin(animTime * 20.0) * 0.3;

    // --- 1. Tail Fin ---
    final tailWag = sin(animTime * 10.0) * 0.25;
    canvas.save();
    canvas.translate(center.dx - (w * 0.28 * bodyScaleX), center.dy);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..lineTo(-12, -8)
      ..lineTo(-10, 0)
      ..lineTo(-12, 8)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFBC02D));
    canvas.restore();

    // --- 2. Spines (when puffed) ---
    if (isPuffed && puffFrac > 0.3) {
      final spinePaint = Paint()
        ..color = const Color(0xFFF57F17)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      final spineCount = 12;
      for (int i = 0; i < spineCount; i++) {
        final angle = i * (2 * pi / spineCount);
        final radX = (w * 0.26 * bodyScaleX);
        final radY = (h * 0.26 * bodyScaleY);
        final sx = center.dx + cos(angle) * radX;
        final sy = center.dy + sin(angle) * radY;
        final ex = center.dx + cos(angle) * (radX + 6.0 * puffFrac);
        final ey = center.dy + sin(angle) * (radY + 6.0 * puffFrac);
        canvas.drawLine(Offset(sx, sy), Offset(ex, ey), spinePaint);
      }
    }

    // --- 3. Chubby Round Body ---
    final bodyRect = Rect.fromCenter(
      center: center,
      width: w * 0.52 * bodyScaleX,
      height: h * 0.48 * bodyScaleY,
    );

    final bodyGradient = RadialGradient(
      center: const Alignment(0.2, -0.3),
      radius: 0.8,
      colors: const [
        Color(0xFFFFF59D), // Pale yellow back highlight
        Color(0xFFFFEE58), // Bright lemon yellow
        Color(0xFFFBC02D), // Golden underbelly
      ],
    ).createShader(bodyRect);
    canvas.drawOval(bodyRect, Paint()..shader = bodyGradient);

    // Soft dorsal rim sheen
    final rimSheen = Paint()
      ..color = Colors.white.withValues(alpha: 0.40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawArc(bodyRect, -pi * 0.85, pi * 0.70, false, rimSheen);

    // Mottled olive spots along back
    final spotPaint = Paint()..color = const Color(0xFF9E9D24).withOpacity(0.5);
    canvas.drawCircle(Offset(center.dx - 4, center.dy - 6 * bodyScaleY), 2.5, spotPaint);
    canvas.drawCircle(Offset(center.dx + 4, center.dy - 8 * bodyScaleY), 3.0, spotPaint);
    canvas.drawCircle(Offset(center.dx - 10, center.dy - 2 * bodyScaleY), 2.2, spotPaint);

    // --- 4. Fluttering Pectoral Fin ---
    canvas.save();
    canvas.translate(center.dx + 4, center.dy + 4);
    canvas.rotate(finFlutter);
    final pectFin = Path()
      ..moveTo(0, 0)
      ..cubicTo(6, -6, 12, -4, 10, 2)
      ..cubicTo(8, 6, 2, 6, 0, 0)
      ..close();
    canvas.drawPath(pectFin, Paint()..color = const Color(0xFFFFD54F));
    canvas.restore();

    // --- 5. Expressive Big Round Eyes ---
    final eyeRadius = isPuffed ? 5.5 : 4.5;
    final eyePos = Offset(center.dx + (w * 0.15 * bodyScaleX), center.dy - 4);

    // White sclera
    canvas.drawCircle(eyePos, eyeRadius, Paint()..color = Colors.white);
    // Black pupil with surprise dilation
    final pupilRadius = isPuffed ? 3.0 : 2.2;
    canvas.drawCircle(eyePos, pupilRadius, Paint()..color = const Color(0xFF212121));
    // Eye sparkle
    canvas.drawCircle(Offset(eyePos.dx + 1.2, eyePos.dy - 1.2), 1.0, Paint()..color = Colors.white);

    // --- 6. Tiny Pouty Beak / Mouth ---
    final mouthPos = Offset(center.dx + (w * 0.26 * bodyScaleX), center.dy + 2);
    final mouthPaint = Paint()..color = const Color(0xFFF57F17);
    if (isPuffed) {
      canvas.drawCircle(
        mouthPos,
        3.0,
        Paint()
          ..color = const Color(0xFFF57F17)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    } else {
      // Pouty lips
      canvas.drawOval(Rect.fromCenter(center: mouthPos, width: 4, height: 3), mouthPaint);
    }

    canvas.restore();
  }
}
