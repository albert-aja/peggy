import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/tier3_majestic_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class OrcaCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      tier3MajesticItems.firstWhere((i) => i.id == 'c_orca');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Powerful, commanding mammalian surge
    final stroke = pow((sin(animTime * 2.6) + 1.0) / 2.0, 2.0);
    return baseSpeed * (0.85 + 0.55 * stroke);
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Deep, rhythmic vertical undulation
    component.position.y += sin(animTime * 2.6) * 0.4;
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

    final flukeStroke = sin(animTime * 2.6) * 0.22;

    // --- 1. Fluke (Mammalian Tail Fin) ---
    canvas.save();
    canvas.translate(w * 0.18, center.dy);
    canvas.rotate(flukeStroke);

    final flukePath = Path()
      ..moveTo(0, 0)
      ..cubicTo(-w * 0.08, -h * 0.32, -w * 0.18, -h * 0.40, -w * 0.22, -h * 0.36)
      ..cubicTo(-w * 0.16, -h * 0.10, -w * 0.08, 0, -w * 0.12, 0) // Median notch
      ..cubicTo(-w * 0.08, 0, -w * 0.16, h * 0.10, -w * 0.22, h * 0.36)
      ..cubicTo(-w * 0.18, h * 0.40, -w * 0.08, h * 0.32, 0, 0)
      ..close();
    canvas.drawPath(flukePath, Paint()..color = const Color(0xFF111111));
    canvas.restore();

    // --- 2. Powerful Torpedo Body (Jet Black) ---
    final bodyPath = Path()
      ..moveTo(w * 0.88, center.dy + 2) // Snout
      ..cubicTo(w * 0.84, center.dy - 6, w * 0.72, center.dy - h * 0.30, w * 0.50, center.dy - h * 0.30)
      ..cubicTo(w * 0.34, center.dy - h * 0.26, w * 0.26, center.dy - 8 + flukeStroke * 10, w * 0.16, center.dy - 3 + flukeStroke * 12)
      ..lineTo(w * 0.16, center.dy + 3 + flukeStroke * 12)
      ..cubicTo(w * 0.26, center.dy + 8 + flukeStroke * 10, w * 0.34, center.dy + h * 0.24, w * 0.50, center.dy + h * 0.24)
      ..cubicTo(w * 0.72, center.dy + h * 0.22, w * 0.84, center.dy + 8, w * 0.88, center.dy + 2)
      ..close();

    final orcaGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: const [
        Color(0xFF37474F), // Slate top highlight
        Color(0xFF1B2428), // Deep onyx
        Color(0xFF111111), // Midnight black
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = orcaGradient);

    // Soft dorsal rim sheen (Abyssrium light reflection)
    final dorsalSheen = Path()
      ..moveTo(w * 0.88, center.dy + 2)
      ..cubicTo(w * 0.84, center.dy - 6, w * 0.72, center.dy - h * 0.30, w * 0.50, center.dy - h * 0.30)
      ..cubicTo(w * 0.34, center.dy - h * 0.26, w * 0.26, center.dy - 8 + flukeStroke * 10, w * 0.16, center.dy - 3 + flukeStroke * 12);
    canvas.drawPath(
      dorsalSheen,
      Paint()
        ..color = const Color(0xFF90CAF9).withValues(alpha: 0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    // --- 3. Pure White Markings (Eye Patch, Saddle Patch, Belly) ---
    // Oval white eye patch
    final eyePatch = Path()
      ..addOval(
        Rect.fromCenter(center: Offset(w * 0.74, center.dy - 10), width: 14, height: 7),
      );
    canvas.drawPath(eyePatch, Paint()..color = Colors.white);

    // Gray saddle patch behind dorsal fin
    final saddlePath = Path()
      ..moveTo(w * 0.44, center.dy - h * 0.28)
      ..cubicTo(w * 0.38, center.dy - h * 0.30, w * 0.32, center.dy - h * 0.26, w * 0.28, center.dy - h * 0.20)
      ..lineTo(w * 0.34, center.dy - h * 0.15)
      ..close();
    canvas.drawPath(saddlePath, Paint()..color = const Color(0xFF9E9E9E).withOpacity(0.45));

    // White belly and throat
    final bellyPath = Path()
      ..moveTo(w * 0.84, center.dy + 4)
      ..cubicTo(w * 0.74, center.dy + 4, w * 0.60, center.dy + h * 0.08, w * 0.48, center.dy + h * 0.10)
      ..cubicTo(w * 0.38, center.dy + h * 0.10, w * 0.26, center.dy + h * 0.18, w * 0.20, center.dy + 4)
      ..lineTo(w * 0.20, center.dy + 8)
      ..cubicTo(w * 0.34, center.dy + h * 0.24, w * 0.50, center.dy + h * 0.24, w * 0.72, center.dy + h * 0.22)
      ..lineTo(w * 0.84, center.dy + 4)
      ..close();
    canvas.drawPath(bellyPath, Paint()..color = Colors.white);

    // --- 4. Tall Iconic Dorsal Fin ---
    final dorsalPath = Path()
      ..moveTo(w * 0.52, center.dy - h * 0.28)
      ..lineTo(w * 0.46, center.dy - h * 0.68) // Tall erect fin
      ..cubicTo(w * 0.44, center.dy - h * 0.68, w * 0.40, center.dy - h * 0.58, w * 0.38, center.dy - h * 0.26)
      ..close();
    canvas.drawPath(dorsalPath, Paint()..color = const Color(0xFF111111));

    // --- 5. Paddle Pectoral Flippers ---
    final pectPath = Path()
      ..moveTo(w * 0.64, center.dy + h * 0.06)
      ..cubicTo(w * 0.54, center.dy + h * 0.38, w * 0.46, center.dy + h * 0.40, w * 0.42, center.dy + h * 0.32)
      ..cubicTo(w * 0.48, center.dy + h * 0.18, w * 0.56, center.dy + h * 0.06, w * 0.60, center.dy + 4)
      ..close();
    canvas.drawPath(pectPath, Paint()..color = const Color(0xFF111111));

    // Eye (inside black section just anterior to white patch)
    final eyePos = Offset(w * 0.78, center.dy - 6);
    canvas.drawCircle(eyePos, 2.2, Paint()..color = const Color(0xFF212121));
    canvas.drawCircle(Offset(eyePos.dx + 0.4, eyePos.dy - 0.4), 0.7, Paint()..color = Colors.white);

    // Blowhole puff particles
    final blowholePos = Offset(w * 0.68, center.dy - h * 0.28);
    for (int p = 0; p < 3; p++) {
      final pLife = ((animTime * 30 + p * 15) % 35);
      final px = blowholePos.dx - pLife * 0.4;
      final py = blowholePos.dy - pLife * 0.8;
      final pAlpha = (1.0 - (pLife / 35)).clamp(0.0, 0.6);
      canvas.drawCircle(
        Offset(px, py),
        2.0 + pLife * 0.1,
        Paint()..color = Colors.white.withOpacity(pAlpha),
      );
    }

    canvas.restore();
  }
}
