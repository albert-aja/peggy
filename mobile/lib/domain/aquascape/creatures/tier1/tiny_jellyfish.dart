import 'dart:math';
import 'package:flutter/material.dart';
import 'package:peggy/domain/aquascape/creatures/base_creature_def.dart';
import 'package:peggy/domain/aquascape/models/creature_model.dart';
import 'package:peggy/domain/aquascape/models/eco_layer.dart';

class TinyJellyfishCreature extends BaseCreatureDef {
  @override
  final AquascapeCreatureItem item = const AquascapeCreatureItem(
    id: 'c_tiny_jellyfish',
    name: 'Tiny Jellyfish',
    scientificName: 'Aurelia aurita ephyra',
    tier: CreatureTier.tier1Common,
    category: CreatureCategory.invertebrate,
    preferredLayer: EcoLayerType.surface,
    bodyShape: BodyShapeType.jellyfishBell,
    description: 'Gentle, pulsating transparent moon jelly bell dancing in soft sunlit currents.',
    primaryColor: Color(0xFFB3E5FC),
    secondaryColor: Color(0xFFE1BEE7),
    accentColor: Colors.white,
    bioluminescentGlow: Color(0xFF80D8FF),
    baseScale: 1.1,
    swimSpeed: 18.0,
    oscillationRate: 2.2,
    pearlCost: 20,
    coinCost: 200,
    isDefaultUnlocked: true,
  );

  @override
  double computeSpeed(double baseSpeed, double animTime) {
    // Pulsing propulsion: accelerates upwards during bell contraction
    final pulse = sin(animTime * item.oscillationRate * 2.0);
    return baseSpeed * (pulse > 0 ? (0.4 + pulse * 1.6) : 0.25);
  }

  @override
  void paint(
    Canvas canvas,
    Size size,
    double animTime, {
    bool isFacingLeft = false,
    bool isNightOrDeep = false,
  }) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);

    if (isFacingLeft) {
      canvas.scale(-1.0, 1.0);
    }
    canvas.scale(item.baseScale, item.baseScale);

    final pulseRate = item.oscillationRate * 2.0;
    final pulse = sin(animTime * pulseRate);

    // Bell expands horizontally and contracts vertically on intake, then narrows and elongates on thrust
    final bellScaleX = 1.0 + pulse * 0.18;
    final bellScaleY = 1.0 - pulse * 0.22;

    // 1. Bioluminescent Glow Halo
    final glowPaint = Paint()
      ..color = (item.bioluminescentGlow ?? const Color(0xFF80D8FF))
          .withValues(alpha: 0.35 + 0.15 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawCircle(const Offset(0, -6), 22, glowPaint);

    // 2. Trailing Tentacles (undulating in wake)
    final tentaclePaint = Paint()
      ..color = item.secondaryColor.withValues(alpha: 0.6)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (int i = -4; i <= 4; i++) {
      final tX = i * 3.5 * bellScaleX;
      final waveOffset = i * 0.45;
      final tWave = sin(animTime * 3.5 + waveOffset) * 6.0;
      final tWave2 = cos(animTime * 4.0 + waveOffset) * 4.0;

      final tentaclePath = Path()
        ..moveTo(tX, 2)
        ..cubicTo(tX + tWave * 0.6, 12, tX - tWave2, 22, tX + tWave, 34);
      canvas.drawPath(tentaclePath, tentaclePaint);
    }

    // 3. Central Oral Arms (Lacy frilled ribbons in center)
    final oralArmPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    for (int j = -1; j <= 1; j++) {
      final oX = j * 4.0;
      final oWave = sin(animTime * 3.0 + j) * 4.0;
      final oralPath = Path()
        ..moveTo(oX, 0)
        ..quadraticBezierTo(oX + oWave, 10, oX - oWave, 22);
      canvas.drawPath(oralPath, oralArmPaint);
    }

    // 4. Translucent Umbrella Bell
    canvas.save();
    canvas.scale(bellScaleX, bellScaleY);

    final bellRect = const Rect.fromLTWH(-20, -22, 40, 26);
    final bellGradient = RadialGradient(
      center: const Alignment(0, -0.4),
      radius: 0.85,
      colors: [
        Colors.white.withValues(alpha: 0.85),
        item.primaryColor.withValues(alpha: 0.6),
        item.secondaryColor.withValues(alpha: 0.4),
      ],
    ).createShader(bellRect);

    final bellPath = Path()
      ..moveTo(-18, 0)
      ..cubicTo(-22, -18, 22, -18, 18, 0)
      ..cubicTo(14, 4, -14, 4, -18, 0)
      ..close();
    canvas.drawPath(bellPath, Paint()..shader = bellGradient);

    // Bell Scalloped Rim
    final rimPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(bellPath, rimPaint);

    // 5. Inner Horseshoe Gonad Rings (classic moon jelly pattern)
    final gonadPaint = Paint()
      ..color = const Color(0xFFCE93D8).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawCircle(const Offset(-6, -8), 3.5, gonadPaint);
    canvas.drawCircle(const Offset(6, -8), 3.5, gonadPaint);
    canvas.drawCircle(const Offset(-4, -14), 3.0, gonadPaint);
    canvas.drawCircle(const Offset(4, -14), 3.0, gonadPaint);

    canvas.restore();
    canvas.restore();
  }
}
