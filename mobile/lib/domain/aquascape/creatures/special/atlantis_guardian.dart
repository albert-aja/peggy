import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/catalogue/special_mythical_items.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/presentation/game/aquascape/components/creature_component.dart';

class AtlantisGuardianCreature extends BaseCreatureDef {
  @override
  AquascapeCreatureItem get item =>
      specialMythicalItems.firstWhere((i) => i.id == 'c_atlantis_guardian');

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Steady, stoic sentinel glide
    return baseSpeed * (1.0 + 0.1 * sin(animTime * 1.5));
  }

  @override
  void updateMovement(CreatureComponent component, double dt, double animTime) {
    // Stately hovering hover in the deep trenches
    component.position.y += sin(animTime * 1.4) * 0.2;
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

    final glowPulse = (sin(animTime * 3.0) + 1.0) / 2.0;

    // --- 1. Ancient Runic Aura ---
    final runeAuraPaint = Paint()
      ..color = const Color(0xFF64FFDA).withOpacity(0.25 + 0.2 * glowPulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);
    canvas.drawCircle(center, w * 0.38, runeAuraPaint);

    // --- 2. Armored Body Torso ---
    final bodyPath = Path()
      ..moveTo(w * 0.65, center.dy - h * 0.35)
      ..lineTo(w * 0.35, center.dy - h * 0.35)
      ..lineTo(w * 0.25, center.dy)
      ..lineTo(w * 0.35, center.dy + h * 0.35)
      ..lineTo(w * 0.65, center.dy + h * 0.35)
      ..lineTo(w * 0.75, center.dy)
      ..close();

    final armorGradient = LinearGradient(
      colors: const [
        Color(0xFF004D40), // Deep spruce teal
        Color(0xFF00695C),
        Color(0xFF00796B),
      ],
    ).createShader(bodyPath.getBounds());
    canvas.drawPath(bodyPath, Paint()..shader = armorGradient);

    // Gold trim
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = const Color(0xFFFFB300)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // --- 3. Glowing Teal Atlantean Runes ---
    final runePaint = Paint()
      ..color = Color.lerp(
        const Color(0xFF64FFDA),
        Colors.white,
        glowPulse,
      )!
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke;

    final rune1 = Path()
      ..moveTo(center.dx - 8, center.dy - 12)
      ..lineTo(center.dx, center.dy - 4)
      ..lineTo(center.dx + 8, center.dy - 12);
    canvas.drawPath(rune1, runePaint);

    final rune2 = Path()
      ..moveTo(center.dx - 10, center.dy)
      ..lineTo(center.dx + 10, center.dy);
    canvas.drawPath(rune2, runePaint);

    final rune3 = Path()
      ..moveTo(center.dx - 8, center.dy + 12)
      ..lineTo(center.dx, center.dy + 4)
      ..lineTo(center.dx + 8, center.dy + 12);
    canvas.drawPath(rune3, runePaint);

    // Center pearl power core
    final corePos = Offset(center.dx, center.dy);
    canvas.drawCircle(corePos, 5.0, Paint()..color = const Color(0xFF64FFDA));
    canvas.drawCircle(corePos, 2.5, Paint()..color = Colors.white);

    // --- 4. Pearl Spear on Right Hand ---
    final spearX = w * 0.78;
    final spearTilt = sin(animTime * 2.0) * 0.08;
    canvas.save();
    canvas.translate(spearX, center.dy);
    canvas.rotate(spearTilt);

    // Shaft
    final shaftPaint = Paint()
      ..color = const Color(0xFFFFD54F)
      ..strokeWidth = 2.8;
    canvas.drawLine(Offset(0, -h * 0.55), Offset(0, h * 0.55), shaftPaint);

    // Glowing Spearhead
    final spearHead = Path()
      ..moveTo(-5, -h * 0.42)
      ..lineTo(0, -h * 0.60)
      ..lineTo(5, -h * 0.42)
      ..close();
    canvas.drawPath(spearHead, Paint()..color = const Color(0xFF64FFDA));
    canvas.drawPath(
      spearHead,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Energy rings circling spear
    final ringPaint = Paint()
      ..color = const Color(0xFF64FFDA).withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final ringY = -h * 0.30 + sin(animTime * 6.0) * 10;
    canvas.drawOval(Rect.fromCenter(center: Offset(0, ringY), width: 14, height: 4), ringPaint);
    canvas.restore();

    // --- 5. Hydra Shield on Left Side ---
    final shieldCenter = Offset(w * 0.28, center.dy);
    final shieldPath = Path()
      ..moveTo(shieldCenter.dx, shieldCenter.dy - 18)
      ..quadraticBezierTo(shieldCenter.dx - 12, shieldCenter.dy - 12, shieldCenter.dx - 10, shieldCenter.dy + 6)
      ..lineTo(shieldCenter.dx, shieldCenter.dy + 20)
      ..lineTo(shieldCenter.dx + 10, shieldCenter.dy + 6)
      ..quadraticBezierTo(shieldCenter.dx + 12, shieldCenter.dy - 12, shieldCenter.dx, shieldCenter.dy - 18)
      ..close();

    canvas.drawPath(shieldPath, Paint()..color = const Color(0xFF004D40));
    canvas.drawPath(
      shieldPath,
      Paint()
        ..color = const Color(0xFFFFB300)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    // Shield emblem
    canvas.drawCircle(shieldCenter, 4.0, Paint()..color = const Color(0xFF64FFDA));

    canvas.restore();
  }
}
