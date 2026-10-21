import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/special_mythical_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class RoboFishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      specialMythicalItems.firstWhere((i) => i.id == 'c_robo_fish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Sharp cybernetic hydro-jet burst pattern
    final pulse = pow((sin(animTime * 6.0) + 1.0) / 2.0, 3.0);
    return baseSpeed * (0.8 + 0.6 * pulse);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Sharp angular micro-corrections characteristic of a drone/automaton
    final jitter = sin(animTime * 12.0) > 0.85 ? 0.4 : 0.0;
    component.position.y += (sin(animTime * 4.0) * 0.3) + jitter;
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

    final tailWag = sin(animTime * 10.0) * 0.22;
    final pulseGlow = (sin(animTime * 5.0) + 1.0) / 2.0;

    // --- 1. Mechanical Tail Segments ---
    canvas.save();
    canvas.translate(w * 0.25, center.dy);
    canvas.rotate(tailWag);

    // Segment 1 (Titanium connector)
    final jointPaint = Paint()..color = const Color(0xFF455A64);
    canvas.drawCircle(Offset.zero, 5.0, jointPaint);

    // Segment 2 (Fin arm)
    final finArmPath = Path()
      ..moveTo(0, -4)
      ..lineTo(-w * 0.16, -10)
      ..lineTo(-w * 0.22, 0)
      ..lineTo(-w * 0.16, 10)
      ..lineTo(0, 4)
      ..close();
    canvas.drawPath(finArmPath, Paint()..color = const Color(0xFF263238));

    // LED Fin Blade (Glowing Cyan Polycarbonate)
    final finBladePath = Path()
      ..moveTo(-w * 0.16, -12)
      ..lineTo(-w * 0.32, -18)
      ..lineTo(-w * 0.26, 0)
      ..lineTo(-w * 0.32, 18)
      ..lineTo(-w * 0.16, 12)
      ..close();
    final ledFinPaint = Paint()
      ..color = Color.lerp(
        const Color(0xFF00E5FF).withOpacity(0.6),
        const Color(0xFF18FFFF),
        pulseGlow,
      )!
      ..style = PaintingStyle.fill;
    canvas.drawPath(finBladePath, ledFinPaint);

    // Fin circuit lines
    final circuitPaint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-6, 0), Offset(-w * 0.26, 0), circuitPaint);
    canvas.restore();

    // --- 2. Segmented Chassis Hull ---
    final hullPath = Path()
      ..moveTo(w * 0.85, center.dy) // Sharp nose cone
      ..lineTo(w * 0.65, center.dy - h * 0.30)
      ..lineTo(w * 0.40, center.dy - h * 0.28)
      ..lineTo(w * 0.22, center.dy - h * 0.14)
      ..lineTo(w * 0.22, center.dy + h * 0.14)
      ..lineTo(w * 0.40, center.dy + h * 0.28)
      ..lineTo(w * 0.65, center.dy + h * 0.30)
      ..close();

    final hullGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF546E7A), // Gunmetal highlight
        Color(0xFF37474F), // Dark alloy
        Color(0xFF212121), // Carbon core
      ],
    ).createShader(hullPath.getBounds());

    canvas.drawPath(hullPath, Paint()..shader = hullGradient);

    // Hull armor panel seams
    final seamPaint = Paint()
      ..color = const Color(0xFF1B2428)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.62, center.dy - h * 0.28),
      Offset(w * 0.62, center.dy + h * 0.28),
      seamPaint,
    );
    canvas.drawLine(
      Offset(w * 0.42, center.dy - h * 0.26),
      Offset(w * 0.42, center.dy + h * 0.26),
      seamPaint,
    );

    // --- 3. Glowing Neon Circuit Tracks ---
    final neonPaint = Paint()
      ..color = Color.lerp(
        const Color(0xFF00E5FF),
        const Color(0xFF80D8FF),
        pulseGlow,
      )!
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final circuit1 = Path()
      ..moveTo(w * 0.72, center.dy)
      ..lineTo(w * 0.52, center.dy - 6)
      ..lineTo(w * 0.35, center.dy - 6);
    canvas.drawPath(circuit1, neonPaint);

    final circuit2 = Path()
      ..moveTo(w * 0.58, center.dy + 8)
      ..lineTo(w * 0.44, center.dy + 8)
      ..lineTo(w * 0.32, center.dy + 4);
    canvas.drawPath(circuit2, neonPaint);

    // --- 4. Dorsal Solar Fin ---
    final dorsalPath = Path()
      ..moveTo(w * 0.58, center.dy - h * 0.28)
      ..lineTo(w * 0.46, center.dy - h * 0.48)
      ..lineTo(w * 0.34, center.dy - h * 0.42)
      ..lineTo(w * 0.36, center.dy - h * 0.25)
      ..close();
    canvas.drawPath(
      dorsalPath,
      Paint()..color = const Color(0xFF00E5FF).withOpacity(0.45 + 0.3 * pulseGlow),
    );

    // --- 5. Red Laser Optic Eye ---
    final eyePos = Offset(w * 0.74, center.dy - 3);
    // Bezel ring
    canvas.drawCircle(eyePos, 4.5, Paint()..color = const Color(0xFF263238));
    // Red glowing core
    final laserPaint = Paint()
      ..color = const Color(0xFFFF1744)
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2.0);
    canvas.drawCircle(eyePos, 2.8, laserPaint);
    // Center pinpoint
    canvas.drawCircle(eyePos, 1.0, Paint()..color = Colors.white);

    // Laser scan cone projection
    final scanCone = Path()
      ..moveTo(eyePos.dx + 2, eyePos.dy)
      ..lineTo(w * 1.02, eyePos.dy - 10)
      ..lineTo(w * 1.02, eyePos.dy + 10)
      ..close();
    final scanGradient = LinearGradient(
      colors: [
        const Color(0xFFFF1744).withOpacity(0.35),
        const Color(0xFFFF1744).withOpacity(0.0),
      ],
    ).createShader(scanCone.getBounds());
    canvas.drawPath(scanCone, Paint()..shader = scanGradient);

    canvas.restore();
  }
}
