import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier1_common_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class GobyFishCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier1CommonItems.firstWhere((i) => i.id == 'c_goby_fish');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Perch on bottom, sudden forward scoot
    final scoot = (sin(animTime * 3.0) + 1.0) / 2.0;
    return scoot > 0.75 ? baseSpeed * 1.8 : baseSpeed * 0.2;
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Little hops along the bottom sand substrate
    final hop = sin(animTime * 3.0);
    component.position.y += hop > 0.75 ? -0.3 : 0.1;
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

    final tailWag = sin(animTime * 8.0) * 0.2;

    // --- 1. Rounded Fan Tail ---
    canvas.save();
    canvas.translate(w * 0.20, center.dy + 2);
    canvas.rotate(tailWag);
    final tailPath = Path()
      ..moveTo(0, 0)
      ..arcToPoint(const Offset(-12, 0), radius: const Radius.circular(8), clockwise: false)
      ..close();
    canvas.drawPath(tailPath, Paint()..color = const Color(0xFFFFCA28));
    canvas.restore();

    // --- 2. Slender Bottom-Perching Body ---
    final bodyPath = Path()
      ..moveTo(w * 0.82, center.dy - 2) // Blunt snout
      ..cubicTo(w * 0.76, center.dy - h * 0.20, w * 0.45, center.dy - h * 0.20, w * 0.22, center.dy)
      ..lineTo(w * 0.20, center.dy + 4)
      ..lineTo(w * 0.45, center.dy + h * 0.18) // Flat belly
      ..lineTo(w * 0.76, center.dy + h * 0.16)
      ..close();

    final bodyGradient = LinearGradient(
      colors: const [
        Color(0xFFFFEE58), // Sunny yellow
        Color(0xFFFFCA28), // Golden amber
        Color(0xFFE0E0E0), // White sand belly
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);

    // Blue metallic spots characteristic of watchman gobies
    final blueSpot = Paint()..color = const Color(0xFF00E5FF);
    canvas.drawCircle(Offset(w * 0.65, center.dy - 4), 1.5, blueSpot);
    canvas.drawCircle(Offset(w * 0.55, center.dy - 2), 1.6, blueSpot);
    canvas.drawCircle(Offset(w * 0.45, center.dy - 4), 1.5, blueSpot);
    canvas.drawCircle(Offset(w * 0.35, center.dy), 1.4, blueSpot);

    // --- 3. Pelvic Propping Fins (Paws on Sand) ---
    final pelvicPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.62, center.dy + h * 0.15),
      Offset(w * 0.60, center.dy + h * 0.35),
      pelvicPaint,
    );

    // --- 4. High-Set Upward-Watching Bulbous Eyes ---
    final eyePos = Offset(w * 0.74, center.dy - h * 0.18);
    canvas.drawCircle(eyePos, 3.8, Paint()..color = const Color(0xFFFFD54F));
    canvas.drawCircle(eyePos, 2.5, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(eyePos.dx + 0.8, eyePos.dy - 0.8), 0.9, Paint()..color = Colors.white);

    canvas.restore();
  }
}
