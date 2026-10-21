import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GiantOctopusCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_giant_octopus');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Heavy siphon contraction thrust cycle
    final siphonCycle = (sin(animTime * 1.8) + 1.0) / 2.0;
    return baseSpeed * (0.4 + 1.2 * pow(siphonCycle, 3.0));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Cephalopod jet burst with vertical buoyancy recovery
    final jet = sin(animTime * 1.8);
    component.position.y += jet > 0.5 ? -0.4 : 0.15;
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

    final pulse = (sin(animTime * 1.8) + 1.0) / 2.0;

    // --- 1. Siphon Jet Water Disturbance ---
    if (pulse > 0.6) {
      final jetOrigin = Offset(w * 0.72, center.dy + 8);
      final jetPaint = Paint()
        ..color = Colors.white.withOpacity((pulse - 0.6) * 0.8)
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;
      for (int j = 0; j < 3; j++) {
        final jx = jetOrigin.dx + (j * 8);
        canvas.drawCircle(Offset(jx, jetOrigin.dy), 3.0 + j * 2.0, jetPaint);
      }
    }

    // --- 2. 8 Massive Coiling Crimson Tentacles ---
    final crimsonDark = const Color(0xFFB71C1C);
    final crimsonBright = const Color(0xFFE53935);
    final suctionColor = const Color(0xFFFFCDD2);

    final tentaclePaint = Paint()
      ..color = crimsonDark
      ..strokeWidth = 4.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final baseOrigin = Offset(w * 0.52, center.dy);

    for (int t = 0; t < 8; t++) {
      final angleSpread = (t - 3.5) * 0.22;
      final tPath = Path()..moveTo(baseOrigin.dx, baseOrigin.dy);

      final tLen = w * 0.42;
      final waveSpeed = animTime * 2.8 + t * 0.8;

      for (double d = 0; d <= tLen; d += 8) {
        final frac = d / tLen;
        final curl = sin(waveSpeed - frac * pi * 2.2) * (14.0 * frac);
        final x = baseOrigin.dx - d;
        final y = baseOrigin.dy + sin(angleSpread) * (d * 0.8) + curl;
        tPath.lineTo(x, y);

        // Suction cups along the inner edge
        if (d > 12 && ((d / 12).floor() % 2 == 0)) {
          canvas.drawCircle(Offset(x, y + 2), 1.8, Paint()..color = suctionColor);
        }
      }
      canvas.drawPath(tPath, tentaclePaint);
    }

    // --- 3. Enormous Bulbous Mantle ---
    final mantleCenter = Offset(w * 0.68, center.dy);
    final mantleRect = Rect.fromCenter(
      center: mantleCenter,
      width: w * 0.45,
      height: h * 0.48,
    );

    final mantleGradient = RadialGradient(
      center: const Alignment(0.2, -0.3),
      radius: 0.8,
      colors: [
        crimsonBright,
        crimsonDark,
        const Color(0xFF4A0E17),
      ],
    ).createShader(mantleRect);
    canvas.drawOval(mantleRect, Paint()..shader = mantleGradient);

    // Bioluminescent glow pulse in deep ocean
    if (isNightOrDeep) {
      final glowPaint = Paint()
        ..color = const Color(0xFFFF5252).withOpacity(0.3 + 0.25 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
      canvas.drawOval(mantleRect, glowPaint);
    }

    // Siphon tube underneath mantle
    final siphonPath = Path()
      ..moveTo(w * 0.64, center.dy + h * 0.16)
      ..lineTo(w * 0.74, center.dy + h * 0.22)
      ..lineTo(w * 0.72, center.dy + h * 0.12)
      ..close();
    canvas.drawPath(siphonPath, Paint()..color = crimsonDark);

    // --- 4. Hypnotic Cephalopod Eyes ---
    final eyePos = Offset(w * 0.58, center.dy - 6);
    // Outer lid
    canvas.drawOval(
      Rect.fromCenter(center: eyePos, width: 9, height: 12),
      Paint()..color = const Color(0xFF4A0E17),
    );
    // Golden iris
    canvas.drawOval(
      Rect.fromCenter(center: eyePos, width: 7, height: 10),
      Paint()..color = const Color(0xFFFFD54F),
    );
    // Horizontal slit pupil
    canvas.drawRect(
      Rect.fromCenter(center: eyePos, width: 6.5, height: 2.2),
      Paint()..color = Colors.black,
    );
    // White eye shine
    canvas.drawCircle(Offset(eyePos.dx + 1.5, eyePos.dy - 2), 1.0, Paint()..color = Colors.white);

    canvas.restore();
  }
}
