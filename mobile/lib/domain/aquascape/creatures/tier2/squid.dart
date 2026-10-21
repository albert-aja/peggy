import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier2_character_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class SquidCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier2CharacterItems.firstWhere((i) => i.id == 'c_squid');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Jet burst propulsion
    final jet = pow((sin(animTime * 3.0) + 1.0) / 2.0, 3.0);
    return baseSpeed * (0.6 + 0.8 * jet);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Backward jet pulse
    final pulse = sin(animTime * 3.0);
    component.position.y += pulse > 0.6 ? -0.3 : 0.1;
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

    final chromaPulse = (sin(animTime * 2.5) + 1.0) / 2.0;
    final jetBurst = sin(animTime * 3.0);

    // --- 1. Trailing Tentacles at the Rear (Left) ---
    // During jet burst, tentacles streamline together; during glide they spread out
    final spread = jetBurst > 0.4 ? 0.3 : 1.0;
    final tentaclePaint = Paint()
      ..color = const Color(0xFF80D8FF).withOpacity(0.85)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final headPos = Offset(w * 0.42, center.dy);

    for (int t = 0; t < 6; t++) {
      final tAngle = (t - 2.5) * 0.16 * spread;
      final tPath = Path()..moveTo(headPos.dx, headPos.dy);
      final tLen = w * 0.35 + (t % 2 == 0 ? 10 : 0);

      for (double d = 0; d <= tLen; d += 6) {
        final frac = d / tLen;
        final wave = sin(animTime * 6.0 - frac * pi * 2.0 + t) * (4.0 * frac * spread);
        final tx = headPos.dx - d;
        final ty = headPos.dy + sin(tAngle) * d + wave;
        tPath.lineTo(tx, ty);
      }
      canvas.drawPath(tPath, tentaclePaint);
    }

    // --- 2. Hydrodynamic Mantle Cone ---
    final mantlePath = Path()
      ..moveTo(headPos.dx, center.dy - h * 0.16)
      ..cubicTo(w * 0.60, center.dy - h * 0.22, w * 0.80, center.dy - h * 0.14, w * 0.90, center.dy) // Pointed apex
      ..cubicTo(w * 0.80, center.dy + h * 0.14, w * 0.60, center.dy + h * 0.22, headPos.dx, center.dy + h * 0.16)
      ..close();

    // Iridescent chromatic gradient
    final mantleGradient = LinearGradient(
      colors: [
        Color.lerp(const Color(0xFF00B0FF), const Color(0xFF00E5FF), chromaPulse)!,
        Color.lerp(const Color(0xFF80D8FF), const Color(0xFFB388FF), chromaPulse)!,
        Color.lerp(const Color(0xFFE1BEE7), Colors.white, chromaPulse)!,
      ],
    ).createShader(mantlePath.getBounds());
    canvas.drawPath(mantlePath, Paint()..shader = mantleGradient);

    // --- 3. Undulating Lateral Fin Wings ---
    final finWave = sin(animTime * 8.0) * 0.15;
    final topFin = Path()
      ..moveTo(w * 0.58, center.dy - h * 0.16)
      ..cubicTo(w * 0.72, center.dy - h * 0.36 + finWave * 10, w * 0.84, center.dy - h * 0.30, w * 0.90, center.dy)
      ..close();
    canvas.drawPath(topFin, Paint()..color = const Color(0xFF80D8FF).withOpacity(0.55));

    final botFin = Path()
      ..moveTo(w * 0.58, center.dy + h * 0.16)
      ..cubicTo(w * 0.72, center.dy + h * 0.36 - finWave * 10, w * 0.84, center.dy + h * 0.30, w * 0.90, center.dy)
      ..close();
    canvas.drawPath(botFin, Paint()..color = const Color(0xFF80D8FF).withOpacity(0.55));

    // --- 4. Glowing Bigfin Eyes ---
    final eyePos = Offset(w * 0.46, center.dy - 5);
    // Outer metallic ring
    canvas.drawCircle(eyePos, 4.2, Paint()..color = const Color(0xFF0091EA));
    // Glowing turquoise iris
    canvas.drawCircle(eyePos, 3.0, Paint()..color = const Color(0xFF18FFFF));
    // Crescent pupil
    canvas.drawCircle(eyePos, 1.8, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(eyePos.dx + 0.8, eyePos.dy - 0.8), 0.8, Paint()..color = Colors.white);

    canvas.restore();
  }
}
